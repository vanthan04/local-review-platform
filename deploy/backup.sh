#!/bin/sh
# Saves the database to deploy/backups and keeps two weeks: sh deploy/backup.sh
. "$(dirname "$0")/common.sh"

mkdir -p backups
file="backups/$(date -u +%Y%m%dT%H%M%SZ).dump"
trap 'rm -f "$file.partial"' EXIT
compose exec -T db pg_dump -Fc -U api local_review > "$file.partial"
# Fails when the file is damaged.
compose exec -T db pg_restore --list < "$file.partial" > /dev/null
mv "$file.partial" "$file"
find backups -name '*.dump' -mtime +14 -delete
echo "Saved deploy/$file"
