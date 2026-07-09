#!/usr/bin/env bash

set -euo pipefail

HOST_ALIAS="${1:-}"
ENV_FILE="${2:-.env}"
KEEP_REMOTE="${KEEP_REMOTE:-0}"

if [[ -z "${HOST_ALIAS}" ]]; then
  echo "Pakai: bash scripts/push-and-run.sh <host-alias> [env-file]"
  exit 1
fi

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "File env tidak ditemukan: ${ENV_FILE}"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REMOTE_DIR="$(ssh "${HOST_ALIAS}" "mktemp -d /tmp/vps-installer.XXXXXX")"

cleanup_remote() {
  if [[ "${KEEP_REMOTE}" == "1" ]]; then
    echo "Folder remote disimpan di ${HOST_ALIAS}:${REMOTE_DIR}"
    return
  fi

  echo "Menghapus folder temporary di server"
  ssh "${HOST_ALIAS}" "rm -rf '${REMOTE_DIR}'"
}

trap cleanup_remote EXIT

echo "Menyiapkan folder remote di ${HOST_ALIAS}:${REMOTE_DIR}"

echo "Upload file installer"
scp "${PROJECT_DIR}/README.md" "${HOST_ALIAS}:${REMOTE_DIR}/README.md"
scp "${PROJECT_DIR}/vps-setup.env.example" "${HOST_ALIAS}:${REMOTE_DIR}/vps-setup.env.example"
scp -r "${PROJECT_DIR}/scripts" "${HOST_ALIAS}:${REMOTE_DIR}/"
scp "${ENV_FILE}" "${HOST_ALIAS}:${REMOTE_DIR}/.env"

echo "Menjalankan setup di server"
ssh "${HOST_ALIAS}" "chmod +x '${REMOTE_DIR}/scripts/setup-vps.sh' && bash '${REMOTE_DIR}/scripts/setup-vps.sh' '${REMOTE_DIR}/.env'"

echo "Selesai. Login ke server dengan: ssh ${HOST_ALIAS}"
