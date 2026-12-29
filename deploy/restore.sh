#!/bin/sh
# Replaces the database with a backup: sh deploy/restore.sh deploy/backups/<file>
[ -f "${1:-}" ] || { echo 'Usage: sh deploy/restore.sh <backup file>' >&2; exit 1; }
backup=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
. "$(dirname "$0")/common.sh"

# Into a new database first: the current one stays until that has worked.
sql() {
  compose exec -T db psql -v ON_ERROR_STOP=1 -q -U api -d postgres -c "$1"
}
sql 'DROP DATABASE IF EXISTS local_review_restored'
sql 'CREATE DATABASE local_review_restored'
compose exec -T db pg_restore --exit-on-error -U api -d local_review_restored < "$backup"

previous="local_review_before_$(date -u +%Y%m%d%H%M%S)"
compose stop backend
sql "ALTER DATABASE local_review RENAME TO $previous"
sql 'ALTER DATABASE local_review_restored RENAME TO local_review'
compose up -d --wait backend
echo "Restored. The previous database is now $previous: drop it when all is well."
