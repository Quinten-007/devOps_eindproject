#!/usr/bin/env bash
set -euo pipefail
umask 077

TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
BACKUP_ROOT="/opt/backups"
WORK_DIR="${BACKUP_ROOT}/tmp_${TIMESTAMP}"
PASSPHRASE_FILE="/root/.backup_passphrase"
RETENTION_DAYS=7

# Controleer met: docker volume ls
VOLUMES=(
  "memos_data"
  "vaultwarden_data"
  "uptime_kuma_data"
)
# SQLite-diensten kort stoppen voor een consistente kopie
STOP_CONTAINERS=(memos vaultwarden uptime-kuma)

cleanup() {
  rm -rf "$WORK_DIR"
  docker start "${STOP_CONTAINERS[@]}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

[ -f "$PASSPHRASE_FILE" ] || { echo "[FOUT] $PASSPHRASE_FILE ontbreekt"; exit 1; }
mkdir -p "$BACKUP_ROOT" "$WORK_DIR"
chmod 700 "$BACKUP_ROOT"

echo "=== Start backup $TIMESTAMP ==="

echo "[1/6] MySQL-dump (enkel de applicatiedatabase)..."
docker exec todo-db sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" \
  --databases "$MYSQL_DATABASE" --single-transaction --routines --triggers' \
  > "${WORK_DIR}/todo_db.sql"
[ -s "${WORK_DIR}/todo_db.sql" ] || { echo "[FOUT] dump is leeg"; exit 1; }

echo "[2/6] SQLite-diensten stoppen en volumes archiveren..."
docker stop "${STOP_CONTAINERS[@]}" >/dev/null
for VOL in "${VOLUMES[@]}"; do
  docker volume inspect "$VOL" >/dev/null 2>&1 || { echo "[FOUT] volume $VOL bestaat niet"; exit 1; }
  echo "  -> $VOL"
  docker run --rm -v "${VOL}:/source:ro" -v "${WORK_DIR}:/backup" alpine:3.21 \
    tar -czf "/backup/${VOL}.tar.gz" -C /source .
done
docker start "${STOP_CONTAINERS[@]}" >/dev/null

echo "[3/6] Bundelen en versleutelen (zonder plaintext archief op schijf)..."
ENCRYPTED_PATH="${BACKUP_ROOT}/devops_backup_${TIMESTAMP}.tar.gz.gpg"
tar -czf - -C "$WORK_DIR" . | gpg --batch --yes --pinentry-mode loopback \
  --passphrase-file "$PASSPHRASE_FILE" --symmetric --cipher-algo AES256 -o "$ENCRYPTED_PATH"

echo "[4/6] Controleren dat de backup compleet en te ontsleutelen is..."
LISTING=$(gpg --batch --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE" -d "$ENCRYPTED_PATH" | tar -tz)
for NEED in todo_db.sql "${VOLUMES[@]/%/.tar.gz}"; do
  [[ "$LISTING" == *"$NEED"* ]] || { echo "[FOUT] $NEED ontbreekt in de backup"; exit 1; }
done

echo "[5/6] Offsite kopie uploaden (Azure Blob Storage)..."
OFFSITE_CONF="/root/.backup_offsite"
[ -f "$OFFSITE_CONF" ] || { echo "[FOUT] $OFFSITE_CONF ontbreekt (offsite kopie is verplicht)"; exit 1; }
# shellcheck disable=SC1090
. "$OFFSITE_CONF"
: "${OFFSITE_URL:?OFFSITE_URL ontbreekt}" "${OFFSITE_SAS:?OFFSITE_SAS ontbreekt}"
BLOB_NAME="$(basename "$ENCRYPTED_PATH")"
MD5="$(openssl md5 -binary "$ENCRYPTED_PATH" | base64)"
# curl leest zijn instellingen via stdin, zodat de SAS niet in de proceslijst staat
HTTP_CODE="$(curl -sS -o /dev/null -w '%{http_code}' -K - <<EOF || true
url = "${OFFSITE_URL}/${BLOB_NAME}?${OFFSITE_SAS}"
header = "x-ms-blob-type: BlockBlob"
header = "x-ms-version: 2022-11-02"
header = "Content-MD5: ${MD5}"
upload-file = "${ENCRYPTED_PATH}"
EOF
)"
[ "$HTTP_CODE" = "201" ] || { echo "[FOUT] offsite upload mislukt (HTTP ${HTTP_CODE:-geen antwoord})"; exit 1; }
echo "  -> offsite kopie opgeslagen: ${BLOB_NAME}"

echo "[6/6] Backups ouder dan $RETENTION_DAYS dagen verwijderen..."
find "$BACKUP_ROOT" -name "devops_backup_*.tar.gz.gpg" -type f -mtime +"$RETENTION_DAYS" -delete


# Heartbeat naar Uptime Kuma (push-monitor): komt hij uit, dan meldt Kuma dat de back-up niet draaide
if [ -n "${KUMA_PUSH_URL:-}" ]; then
  curl -fsS -m 10 "${KUMA_PUSH_URL}?status=up&msg=backup-ok" >/dev/null || echo "[WAARSCHUWING] heartbeat mislukt"
fi

echo "=== Backup voltooid: $ENCRYPTED_PATH ==="