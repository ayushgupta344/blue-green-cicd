# Troubleshooting Runbook — DeployVision

## 1. Failed AWS CodeBuild

- **Symptoms:** Pipeline stops in `Build` stage (`Build_And_Test` failed).
- **Where to Check:** CloudWatch Log Group `/aws/codebuild/DeployVision-build` or CodeBuild → Build History → Build Logs.
- **Common Causes & Fixes:**
  - *Unit test failure:* Fix the failing test or code in `app/` and push a new commit.
  - *`npm ci` lockfile mismatch:* Run `npm install --package-lock-only` in `app/` and commit updated `package-lock.json`.
  - *Missing `appspec.yml` in artifact:* Verify `buildspec.yml` copies `appspec.yml` into `dist/` and `artifacts.base-directory` is `dist`.

---

## 2. Failed CodeDeploy Lifecycle Hooks

- **Symptoms:** Deployment fails during `ApplicationStop`, `BeforeInstall`, `AfterInstall`, `ApplicationStart`, or `ValidateService`.
- **Where to Check:**
  - AWS CodeDeploy Console → Deployment → **View events** on the failed instance.
  - CloudWatch Log Group `/deployvision/development/application` (`<instance-id>/deploy` and `<instance-id>/app`).
  - On the instance via AWS SSM Session Manager:
    - `/var/log/deployvision/deploy.log`
    - `/var/log/deployvision/app.log`
    - `/var/log/codedeploy-agent/codedeploy-agent.log`
    - `journalctl -u deployvision.service -n 50`
- **Common Causes & Fixes:**
  - *`/bin/bash^M: bad interpreter`:* Windows CRLF line endings. `buildspec.yml` strips `\r` via `sed -i 's/\r$//'`, ensure scripts are packaged through `buildspec.yml`.
  - *`FileAlreadyExistsException` during Install:* Ensure `file_exists_behavior: OVERWRITE` is set in `appspec.yml`.
  - *`ValidateService` timeout:* Check `systemctl status deployvision.service` and `/var/log/deployvision/app.log` for port conflicts or missing env vars in `/etc/deployvision/app.env`.

---

## 3. Unhealthy ALB Targets

- **Symptoms:** ALB target group shows `unhealthy` (`Request timed out` or `Health checks failed with these codes: [503]`).
- **Checks:**
  - Verify `DeployVision-app-sg` allows TCP `3000` from `DeployVision-alb-sg`.
  - Verify `deployvision.service` is listening on `0.0.0.0:3000` (not `127.0.0.1`).
  - Connect via SSM Session Manager and run `curl -i http://127.0.0.1:3000/health`.
  - Check CloudWatch Alarm `DeployVision-blue-tg-unhealthy-hosts` / `DeployVision-green-tg-unhealthy-hosts`.

---

## 4. Failed EC2 Instance Startup / Agent Not Registering

- **Symptoms:** CodeDeploy hangs waiting for replacement instances or reports `CodeDeploy agent was not able to receive the lifecycle event`.
- **Checks:**
  - Verify private subnets have active routes to NAT Gateways (`nat-07c8574471ac7adfe`, `nat-087cd037eab517d55`) so `dnf`, NodeSource, and CodeDeploy S3 installer are reachable.
  - Connect via SSM Session Manager and inspect `/var/log/user-data.log` and `systemctl status codedeploy-agent`.
  - Confirm `DeployVision-ec2-profile` is attached to the Launch Template.

---

## 5. Failed Traffic Switching or Rollback Issues

- **Symptoms:** Replacement fleet succeeds `ValidateService`, then CodeDeploy fails at `AllowTraffic` or `BlockTraffic`.
- **Checks:**
  - Inspect `DeployVision-codedeploy-role` policies (`AWSCodeDeployRole` + `DeployVision-codedeploy-bluegreen` containing `elasticloadbalancing:ModifyListener`, `RegisterTargets`, `DeregisterTargets`, `iam:PassRole`).
  - Verify `DeployVision-blue-tg` and `DeployVision-green-tg` are not attached to any other conflicting listener rule.
  - Confirm `aws_lb_listener.http` has only one default forward action and both target groups belong to the same VPC (`vpc-033a9b85a1c8b609b`).
