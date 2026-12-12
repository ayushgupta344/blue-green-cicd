#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="/var/log/deployvision"
LOG_FILE="${LOG_DIR}/deploy.log"
mkdir -p "${LOG_DIR}"

log() {
  echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] [ApplicationStop] $*" | tee -a "${LOG_FILE}"
}

log "Checking if deployvision.service is running..."
if systemctl list-unit-files --type=service | grep -q "^deployvision.service"; then
  if systemctl is-active --quiet deployvision.service; then
    log "Stopping deployvision.service gracefully..."
    systemctl stop deployvision.service
    log "deployvision.service stopped."
  else
    log "deployvision.service is installed but not active."
  fi
else
  log "deployvision.service not installed yet; skipping stop."
fi
