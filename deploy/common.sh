# Used by the scripts next to it.
set -eu
cd "$(dirname "$0")"
umask 077

compose() {
  docker compose --env-file "${SETTINGS:-settings}" "$@"
}

IMAGE_TAG=$(git rev-parse --short HEAD)
export IMAGE_TAG
