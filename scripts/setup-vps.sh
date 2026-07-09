#!/usr/bin/env bash

set -euo pipefail

ENV_FILE="${1:-.env}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Script ini harus dijalankan sebagai root."
  exit 1
fi

if [[ -f "${ENV_FILE}" ]]; then
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
fi

export DEBIAN_FRONTEND=noninteractive

log() {
  printf '\n[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}

require_ubuntu() {
  if [[ ! -f /etc/os-release ]]; then
    echo "Tidak menemukan /etc/os-release."
    exit 1
  fi

  # shellcheck disable=SC1091
  source /etc/os-release
  if [[ "${ID:-}" != "ubuntu" ]]; then
    echo "Script ini ditujukan untuk Ubuntu. OS terdeteksi: ${ID:-unknown}"
    exit 1
  fi
}

install_base_packages() {
  log "Update apt dan install package dasar"
  apt-get update
  apt-get install -y \
    ca-certificates \
    curl \
    git \
    gnupg \
    lsb-release \
    software-properties-common \
    apt-transport-https
}

install_docker() {
  log "Setup repository Docker"
  install -m 0755 -d /etc/apt/keyrings

  if [[ ! -f /etc/apt/keyrings/docker.asc ]]; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
  fi

  local arch
  arch="$(dpkg --print-architecture)"
  local codename
  codename="$(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")"

  cat >/etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${codename}
Components: stable
Architectures: ${arch}
Signed-By: /etc/apt/keyrings/docker.asc
EOF

  log "Install Docker Engine dan Compose plugin"
  apt-get update
  apt-get install -y \
    containerd.io \
    docker-buildx-plugin \
    docker-ce \
    docker-ce-cli \
    docker-compose-plugin

  systemctl enable docker
  systemctl restart docker
}

install_github_cli() {
  log "Setup repository GitHub CLI"
  mkdir -p /etc/apt/keyrings /etc/apt/sources.list.d

  if [[ ! -f /etc/apt/keyrings/githubcli-archive-keyring.gpg ]]; then
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      -o /etc/apt/keyrings/githubcli-archive-keyring.gpg
    chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  fi

  cat >/etc/apt/sources.list.d/github-cli.list <<EOF
deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main
EOF

  log "Install GitHub CLI"
  apt-get update
  apt-get install -y gh
}

configure_github_auth() {
  if [[ -z "${GH_TOKEN:-}" ]]; then
    log "GH_TOKEN tidak diisi, lewati login GitHub CLI"
    return
  fi

  log "Login GitHub CLI"
  printf '%s' "${GH_TOKEN}" | gh auth login --with-token

  if [[ -n "${GH_USERNAME:-}" ]]; then
    gh auth setup-git
    log "GitHub CLI terhubung untuk user ${GH_USERNAME}"
  fi
}

configure_git_identity() {
  if [[ -n "${GIT_NAME:-}" ]]; then
    git config --global user.name "${GIT_NAME}"
    log "Set git user.name ke ${GIT_NAME}"
  fi

  if [[ -n "${GIT_EMAIL:-}" ]]; then
    git config --global user.email "${GIT_EMAIL}"
    log "Set git user.email ke ${GIT_EMAIL}"
  fi
}

create_app_dir() {
  if [[ -z "${APP_DIR:-}" ]]; then
    return
  fi

  mkdir -p "${APP_DIR}"
  log "Direktori aplikasi siap di ${APP_DIR}"
}

print_versions() {
  log "Versi terpasang"
  docker --version || true
  docker compose version || true
  gh --version | head -n 1 || true
  git --version || true
}

main() {
  require_ubuntu
  install_base_packages
  install_docker
  install_github_cli
  configure_github_auth
  configure_git_identity
  create_app_dir
  print_versions
  log "Setup VPS selesai"
}

main "$@"
