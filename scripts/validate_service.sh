#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="/var/log/deployvision"
LOG_FILE="${LOG_DIR}/deploy.log"
MAX_RETRIES=15
SLEEP_SECONDS=2

mkdir -p "${LOG_DIR}"

log() {
  echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] [ValidateService] $*" | tee -a "${LOG_FILE}"
}

log "Validating DeployVision endpoints on http://127.0.0.1:3000 ..."

for i in $(seq 1 ${MAX_RETRIES}); do
  if HEALTH_RESP=$(curl -fsS "http://127.0.0.1:3000/health" 2>/dev/null); then
    if echo "${HEALTH_RESP}" | grep -q '"healthy"'; then
      READY_RESP=$(curl -fsS "http://127.0.0.1:3000/ready")
      INFO_RESP=$(curl -fsS "http://127.0.0.1:3000/api/info")
      log "Health check passed on attempt ${i}: ${HEALTH_RESP}"
      log "Readiness check passed: ${READY_RESP}"
      log "App info: ${INFO_RESP}"
      exit 0
    fi
  fi
  log "Attempt ${i}/${MAX_RETRIES} not healthy yet; waiting ${SLEEP_SECONDS}s..."
  sleep ${SLEEP_SECONDS}
done

log "ERROR: DeployVision failed health validation after ${MAX_RETRIES} attempts!"
exit 1
