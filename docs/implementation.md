# Implementation Details

## 1. Express Application (`app/`)

- **`app/server.js`:**
  - Uses `dotenv` so environment variables can come from `.env` locally or `/etc/deployvision/app.env` under `systemd` on EC2.
  - Exposes:
    - `GET /`: Serves `public/index.html` dashboard.
    - `GET /api/info`: Returns JSON with `application`, `version`, `environment` (`BLUE` or `GREEN`), `commit`, `deployedAt`, `hostname` (`os.hostname()`), and `status`.
    - `GET /health`: Returns `200` `{ "status": "healthy" }`, or `503` `{ "status": "unhealthy" }` when `APP_HEALTH_FAIL=true` (used to test automated rollback and failure detection).
    - `GET /ready`: Returns `200` `{ "status": "ready" }`.
  - Logs non-health HTTP requests and any failed `/health` responses to stdout (captured in `/var/log/deployvision/app.log` and shipped to CloudWatch).
- **`app/public/index.html` & `style.css`:**
  - Polls `/api/info` and `/health` every 10 seconds, dynamically switches the status card accent between blue (`BLUE`) and green (`GREEN`), and displays the active EC2 `hostname`.
- **`app/tests/app.test.js`:**
  - Uses Node.js built-in `node:test` and `node:assert/strict` (6 tests covering `/`, `/api/info`, `/health` 200, `/health` 503 with `APP_HEALTH_FAIL=true`, `/ready`, and 404).

---

## 2. Build Specification (`buildspec.yml`)

- Runs on `aws/codebuild/amazonlinux-x86_64-standard:5.0` with `nodejs: 22`.
- Executes `npm ci` and `npm test` inside `app/`. Any failing test aborts CodeBuild and blocks the pipeline.
- Builds a clean `dist/` directory containing:
  - `appspec.yml` (root of artifact, LF line endings normalized)
  - `scripts/*.sh` (`chmod +x`, LF line endings normalized)
  - `app/server.js`, `app/package.json`, `app/package-lock.json`, `app/.env.example`, `app/public/`
  - `app/build-metadata.env` (`APP_VERSION`, `COMMIT_SHA`, `BUILD_ID`, `BUILT_AT`)
- Excludes `node_modules/` and `terraform/` from the artifact so deployment packages stay small and clean.
- Also uploads a named release archive to `s3://<artifact-bucket>/releases/deployvision-<version>-<sha>.zip` for easy auditing and manual rollback.

---

## 3. CodeDeploy AppSpec & Lifecycle Scripts

- **`appspec.yml`:** Copies `/app` to `/opt/deployvision/app` with `file_exists_behavior: OVERWRITE` and executes 5 lifecycle hooks as `root`:
  1. `ApplicationStop` → `scripts/stop_application.sh`: Gracefully stops `deployvision.service` if active (safe no-op on fresh replacement instances).
  2. `BeforeInstall` → `scripts/before_install.sh`: Verifies Node.js 22+, prepares `/opt/deployvision/app`, `/etc/deployvision`, `/var/log/deployvision`, and cleans stale app files.
  3. `AfterInstall` → `scripts/install_dependencies.sh`: Runs `npm ci --omit=dev`, generates `/etc/systemd/system/deployvision.service`, runs `systemctl daemon-reload` and `systemctl enable`.
  4. `ApplicationStart` → `scripts/start_application.sh`: Reads `build-metadata.env` and `/etc/deployvision/infra.env`, queries the currently live ALB `/api/info` endpoint to detect whether production is currently `BLUE` or `GREEN`, assigns the *opposite* color to `DEPLOYMENT_COLOR`, writes `/etc/deployvision/app.env`, and restarts `deployvision.service`.
  5. `ValidateService` → `scripts/validate_service.sh`: Retries `http://127.0.0.1:3000/health`, `/ready`, and `/api/info` up to 15 times (every 2s). Exits non-zero if unhealthy, triggering CodeDeploy automatic rollback.

---

## 4. Key Terraform Design Choices

- **Preserving Existing State:** Existing VPC, subnets, IGW, NAT Gateways, security groups, S3 bucket, and IAM roles remain in their original state addresses with **0 destroy/replace operations**.
- **Terraform `lifecycle.ignore_changes`:**
  - `aws_lb_listener.http` ignores `default_action` because CodeDeploy swaps the listener between Blue and Green target groups outside Terraform.
  - `aws_autoscaling_group.app` ignores `target_group_arns` and `load_balancers`.
  - `aws_codedeploy_deployment_group.main` ignores `autoscaling_groups` because CodeDeploy replaces the original ASG with a newly provisioned ASG on every Blue/Green deployment.
- **EC2 Bootstrap (`user_data.sh.tftpl`):**
  - Installs Node.js 22 LTS, Amazon CloudWatch Agent, and starts an initial healthy `BLUE v1.0.0` baseline service so the initial Blue fleet immediately passes ALB `/health` checks.
  - Installs and starts `codedeploy-agent` as the **final** step so CodeDeploy never races with package installation.
