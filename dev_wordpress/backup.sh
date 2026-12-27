#!/usr/bin/env bash
# Usage: ./backup.sh   (keep this next to your compose file)
set -euo pipefail
umask 077
cd "$(dirname "$(readlink -f "$0")")"

BACKUP_DIR="${BACKUP_DIR:-$HOME/backups/$(basename "$PWD")}"
KEEP_DAYS="${KEEP_DAYS:-14}"
STAMP="$(date +%Y-%m-%d_%H%M%S)"
TMP="$BACKUP_DIR/.partial_$STAMP"
mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT

echo "Dumping database..."
docker compose exec -T db sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysqldump -uroot \
  --single-transaction --routines --triggers --events \
  --no-tablespaces --set-gtid-purged=OFF "$MYSQL_DATABASE"' | gzip > "$TMP/db.sql.gz"

echo "Archiving WordPress files..."
rc=0
docker compose exec -T wordpress tar -C /var/www/html -czf - . > "$TMP/wp.tar.gz" || rc=$?
# tar exits 1 if a file changed while being read; anything higher is a real failure
[ "$rc" -le 1 ] || { echo "File backup failed ($rc)"; exit 1; }

if [ -f .env ]; then cp .env "$TMP/env.backup"; fi
for f in compose.yaml compose.yml docker-compose.yaml docker-compose.yml; do
  if [ -f "$f" ]; then cp "$f" "$TMP/"; fi
done

gzip -t "$TMP/db.sql.gz" "$TMP/wp.tar.gz"
(cd "$TMP" && sha256sum db.sql.gz wp.tar.gz > SHA256SUMS)
mv "$TMP" "$BACKUP_DIR/$STAMP"

# prune old backups (only reached if this run succeeded)
find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d -name '20*' -mtime +"$KEEP_DAYS" -exec rm -rf {} +
echo "Backup saved to $BACKUP_DIR/$STAMP"
