#!/usr/bin/env bash
set -euo pipefail
umask 077

if [ $# -lt 1 ] || [ $# -gt 2 ]; then
  echo "Gebruik: $0 <backup.tar.gz.gpg> [--yes]"
  exit 1
fi

ENCRYPTED_FILE="$1"
ASSUME_YES="${2:-}"
PASSPHRASE_FILE="/root/.backup_passphrase"
RESTORE_DIR="/opt/backups/restore_tmp"

VOLUMES=(memos_data vaultwarden_data uptime_kuma_data)
STOP_CONTAINERS=(memos vaultwarden uptime-kuma todo-backend)

[ -f "$ENCRYPTED_FILE" ] || { echo "[FOUT] $ENCRYPTED_FILE bestaat niet"; exit 1; }
[ -f "$PASSPHRASE_FILE" ] || { echo "[FOUT] $PASSPHRASE_FILE ontbreekt"; exit 1; }

trap 'rm -rf "$RESTORE_DIR"' EXIT
trap 'echo "[FOUT] restore mislukt, diensten blijven gestopt zodat er niets verder beschadigd raakt"' ERR
rm -rf "$RESTORE_DIR"; mkdir -p "$RESTORE_DIR"

echo "[1/5] Ontsleutelen en uitpakken..."
gpg --batch --yes --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE" -d "$ENCRYPTED_FILE" \
  | tar -xz -C "$RESTORE_DIR"

echo "[2/5] Controleren dat alles in de backup zit (nog niets gewist)..."
for VOL in "${VOLUMES[@]}"; do
  [ -s "${RESTORE_DIR}/${VOL}.tar.gz" ] || { echo "[FOUT] ${VOL}.tar.gz ontbreekt"; exit 1; }
  tar -tzf "${RESTORE_DIR}/${VOL}.tar.gz" >/dev/null || { echo "[FOUT] ${VOL}.tar.gz is beschadigd"; exit 1; }
done
[ -s "${RESTORE_DIR}/todo_db.sql" ] || { echo "[FOUT] todo_db.sql ontbreekt"; exit 1; }

if [ "$ASSUME_YES" != "--yes" ]; then
  echo "WAARSCHUWING: dit overschrijft de huidige data van ${VOLUMES[*]} en de database todo_db."
  read -r -p "Typ RESTORE om verder te gaan: " ANSWER
  [ "$ANSWER" = "RESTORE" ] || { echo "Afgebroken."; exit 1; }
fi

echo "[3/5] Diensten stoppen..."
docker stop "${STOP_CONTAINERS[@]}" >/dev/null

echo "[4/5] Volumes terugzetten..."
for VOL in "${VOLUMES[@]}"; do
  echo "  -> $VOL"
  docker volume create "$VOL" >/dev/null
  docker run --rm -v "${VOL}:/target" -v "${RESTORE_DIR}:/backup:ro" alpine:3.21 \
    sh -c "rm -rf /target/* /target/..?* /target/.[!.]* 2>/dev/null || true; tar -xzf /backup/${VOL}.tar.gz -C /target"
done

echo "[5/5] MySQL terugzetten..."
docker exec -i todo-db sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < "${RESTORE_DIR}/todo_db.sql"

docker start "${STOP_CONTAINERS[@]}" >/dev/null
echo "=== Restore voltooid ==="
docker ps --format "table {{.Names}}\t{{.Status}}"