#!/bin/sh
# Releases the checked-out commit: sh deploy/deploy.sh
. "$(dirname "$0")/common.sh"

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo 'There are uncommitted changes. Release a commit.' >&2
  exit 1
fi

compose --profile tools build
compose up -d --wait db
if [ -n "$(compose exec -T db psql -U api -d local_review -Atc \
  "SELECT 1 FROM pg_tables WHERE tablename = 'users'")" ]; then
  sh ./backup.sh
fi
compose run --rm migrate
compose up -d --wait

# From inside, so that it also works before the DNS name does.
compose exec -T backend node -e \
  "fetch('http://localhost:3000/api/v1/health/ready').then((r) => process.exit(r.ok ? 0 : 1))"
echo "Released $IMAGE_TAG"
