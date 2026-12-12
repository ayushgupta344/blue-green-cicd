#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="/var/log/deployvision"
LOG_FILE="${LOG_DIR}/deploy.log"
APP_DIR="/opt/deployvision/app"
ENV_DIR="/etc/deployvision"

mkdir -p "${LOG_DIR}" "${APP_DIR}" "${ENV_DIR}"

log() {
  echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] [BeforeInstall] $*" | tee -a "${LOG_FILE}"
}

log "Preparing directories and verifying Node.js runtime..."

if ! command -v node >/dev/null 2>&1; then
  log "Node.js not found. Installing Node.js 22 LTS..."
  curl -fsSL https://rpm.nodesource.com/setup_22.x | bash -
  dnf install -y nodejs
fi

NODE_VERSION=$(node -v)
log "Detected Node.js ${NODE_VERSION}"

log "Cleaning previous application files in ${APP_DIR}..."
rm -rf "${APP_DIR:?}/"*
log "BeforeInstall completed."
