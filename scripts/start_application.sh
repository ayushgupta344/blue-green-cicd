#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="/var/log/deployvision"
LOG_FILE="${LOG_DIR}/deploy.log"
APP_DIR="/opt/deployvision/app"
ENV_FILE="/etc/deployvision/app.env"
INFRA_ENV="/etc/deployvision/infra.env"
METADATA_FILE="${APP_DIR}/build-metadata.env"

mkdir -p "${LOG_DIR}" /etc/deployvision

log() {
  echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] [ApplicationStart] $*" | tee -a "${LOG_FILE}"
}

APP_VERSION="1.0.0"
COMMIT_SHA="unknown"
BUILD_ID="manual"

if [ -f "${METADATA_FILE}" ]; then
  # shellcheck disable=SC1090
  source "${METADATA_FILE}"
fi

# Alternate deployment color relative to the currently live production fleet served by the ALB.
DEPLOYMENT_COLOR="GREEN"
AWS_REGION_VAL="ap-south-1"
if [ -f "${INFRA_ENV}" ]; then
  # shellcheck disable=SC1090
  source "${INFRA_ENV}"
  AWS_REGION_VAL="${AWS_REGION:-ap-south-1}"
fi

ALB_DNS=$(aws elbv2 describe-load-balancers \
  --names "deployvision-alb" \
  --region "${AWS_REGION_VAL}" \
  --query "LoadBalancers[0].DNSName" \
  --output text 2>/dev/null || true)

if [ -n "${ALB_DNS}" ] && [ "${ALB_DNS}" != "None" ]; then
  LIVE_COLOR=$(curl -fsS --max-time 5 "http://${ALB_DNS}/api/info" 2>/dev/null | node -e "let d='';process.stdin.on('data',c=>d+=c);process.stdin.on('end',()=>{try{console.log((JSON.parse(d).environment||'').toUpperCase())}catch{}})" || true)
  if [ "${LIVE_COLOR}" = "BLUE" ]; then
    DEPLOYMENT_COLOR="GREEN"
  elif [ "${LIVE_COLOR}" = "GREEN" ]; then
    DEPLOYMENT_COLOR="BLUE"
  fi
  log "Live ALB (${ALB_DNS}) environment: ${LIVE_COLOR:-unknown} -> Replacement DEPLOYMENT_COLOR=${DEPLOYMENT_COLOR}"
fi

DEPLOYED_AT=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

cat <<EOF > "${ENV_FILE}"
PORT=3000
APP_VERSION=${APP_VERSION}
DEPLOYMENT_COLOR=${DEPLOYMENT_COLOR}
COMMIT_SHA=${COMMIT_SHA}
BUILD_ID=${BUILD_ID}
DEPLOYED_AT=${DEPLOYED_AT}
EOF

log "Wrote ${ENV_FILE} (version=${APP_VERSION}, color=${DEPLOYMENT_COLOR}, commit=${COMMIT_SHA})"
log "Starting deployvision.service..."
systemctl restart deployvision.service
sleep 2

if ! systemctl is-active --quiet deployvision.service; then
  log "ERROR: deployvision.service failed to start!"
  journalctl -u deployvision.service -n 30 --no-pager >> "${LOG_FILE}" 2>&1 || true
  exit 1
fi

log "deployvision.service is active."
