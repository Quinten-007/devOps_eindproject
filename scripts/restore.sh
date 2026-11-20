#!/usr/bin/env bash
set -euo pipefail
umask 077

if [ $# -ne 1 ]; then
  echo "Gebruik: $0 /opt/backups/devops_backup_YYYY-MM-DD_HH-MM-SS.tar.gz.gpg"
  exit 1
fi

ENCRYPTED_FILE="$1"
PASSPHRASE_FILE="/root/.backup_passphrase"
RESTORE_DIR="/opt/backups/restore_tmp"

VOLUMES=(
  "memos_data"
  "vaultwarden_data"
  "uptime_kuma_data"
)
STOP_CONTAINERS=(memos vaultwarden uptime-kuma)

[ -f "$ENCRYPTED_FILE" ] || { echo "[FOUT] $ENCRYPTED_FILE bestaat niet"; exit 1; }
[ -f "$PASSPHRASE_FILE" ] || { echo "[FOUT] $PASSPHRASE_FILE ontbreekt"; exit 1; }

trap 'rm -rf "$RESTORE_DIR"' EXIT
rm -rf "$RESTORE_DIR"; mkdir -p "$RESTORE_DIR"

echo "[1/4] Ontsleutelen en uitpakken..."
gpg --batch --yes --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE" -d "$ENCRYPTED_FILE" \
  | tar -xz -C "$RESTORE_DIR"

echo "[2/4] Diensten stoppen..."
docker stop "${STOP_CONTAINERS[@]}" >/dev/null 2>&1 || true

echo "[3/4] Volumes terugzetten..."
for VOL in "${VOLUMES[@]}"; do
  [ -f "${RESTORE_DIR}/${VOL}.tar.gz" ] || { echo "[FOUT] ${VOL}.tar.gz zit niet in de backup"; exit 1; }
  echo "  -> $VOL"
  docker volume create "$VOL" >/dev/null
  docker run --rm -v "${VOL}:/target" -v "${RESTORE_DIR}:/backup:ro" alpine:3.21 \
    sh -c "rm -rf /target/* /target/..?* /target/.[!.]* 2>/dev/null || true; tar -xzf /backup/${VOL}.tar.gz -C /target"
done

echo "[4/4] MySQL terugzetten..."
[ -f "${RESTORE_DIR}/todo_db.sql" ] || { echo "[FOUT] todo_db.sql zit niet in de backup"; exit 1; }
docker exec -i todo-db sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < "${RESTORE_DIR}/todo_db.sql"

docker start "${STOP_CONTAINERS[@]}" >/dev/null
echo "=== Restore voltooid ==="