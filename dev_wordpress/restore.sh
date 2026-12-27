#!/usr/bin/env bash
# Usage: ./restore.sh backups/2026-12-27_020000
# Usage: make restore.sh BACKUP=backups/2026-12-27_020000
set -euo pipefail
SRC="$(readlink -f "${1:?Usage: ./restore.sh <backup folder> OR make restore BACKUP=<folder>}")"
cd "$(dirname "$(readlink -f "$0")")"

(cd "$SRC" && sha256sum -c SHA256SUMS)
read -rp "This OVERWRITES the current database and files. Type yes: " ok
[ "$ok" = "yes" ] || exit 1

docker compose stop wordpress 2>/dev/null || true
docker compose up -d db

echo "Waiting for MySQL..."
until docker compose exec -T db mysqladmin ping -h127.0.0.1 --silent >/dev/null 2>&1; do sleep 3; done

echo "Restoring database..."
docker compose exec -T db sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot \
  -e "DROP DATABASE IF EXISTS \`$MYSQL_DATABASE\`; CREATE DATABASE \`$MYSQL_DATABASE\`;"'
gunzip -c "$SRC/db.sql.gz" | docker compose exec -T db sh -c \
  'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysql -uroot "$MYSQL_DATABASE"'

echo "Restoring files..."
docker compose run --rm --no-deps -T --entrypoint sh wordpress -c \
  'find /var/www/html -mindepth 1 -delete && tar -C /var/www/html -xzf -' < "$SRC/wp.tar.gz"

docker compose up -d
echo "Restore complete."
