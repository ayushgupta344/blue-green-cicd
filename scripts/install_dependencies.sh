#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="/var/log/deployvision"
LOG_FILE="${LOG_DIR}/deploy.log"
APP_DIR="/opt/deployvision/app"
SERVICE_FILE="/etc/systemd/system/deployvision.service"

mkdir -p "${LOG_DIR}"

log() {
  echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] [AfterInstall] $*" | tee -a "${LOG_FILE}"
}

log "Installing production Node.js dependencies in ${APP_DIR}..."
cd "${APP_DIR}"
npm ci --omit=dev >> "${LOG_FILE}" 2>&1

NODE_BIN=$(command -v node)
log "Configuring systemd unit with Node binary: ${NODE_BIN}"

cat <<EOF > "${SERVICE_FILE}"
[Unit]
Description=DeployVision Node.js Express Application
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=${APP_DIR}
EnvironmentFile=-/etc/deployvision/app.env
ExecStart=${NODE_BIN} ${APP_DIR}/server.js
Restart=always
RestartSec=5
StandardOutput=append:${LOG_DIR}/app.log
StandardError=append:${LOG_DIR}/app.log

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable deployvision.service
log "AfterInstall completed."
