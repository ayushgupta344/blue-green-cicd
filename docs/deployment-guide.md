# Deployment & Live Demonstration Guide (Windows PowerShell)

## 1. Prerequisites

1. AWS CLI v2 configured (`aws sts get-caller-identity` points to account `507974150141`, region `ap-south-1`).
2. Terraform `>= 1.6.0` installed.
3. Node.js `>= 22` installed.
4. AWS CodeDeploy service enabled on the AWS account and GitHub CodeConnections connection in `AVAILABLE` status.

---

## 2. Validate Locally Before Applying

```powershell
cd C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd\app
npm ci
npm test
```

```powershell
cd C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd\terraform
terraform fmt -recursive
terraform init
terraform validate
terraform plan
```

Verify in `terraform plan` that **0 existing resources** (VPC, subnets, NAT gateways, S3 bucket, security groups, IAM roles) are marked for destroy or replacement.

---

## 3. Provision Missing Infrastructure

```powershell
cd C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd\terraform
terraform apply
```

Review the plan summary, type `yes`, and record the outputs:

```powershell
terraform output
```

Key outputs:
- `alb_url` — public HTTP endpoint (`http://deployvision-alb-...ap-south-1.elb.amazonaws.com`)
- `codepipeline_name` — `DeployVision-pipeline`
- `codedeploy_app_name` — `DeployVision-app`
- `codedeploy_deployment_group_name` — `DeployVision-blue-green-dg`

Wait ~3–5 minutes for the initial EC2 instance to complete `user_data`, then verify the initial BLUE `1.0.0` fleet:

```powershell
$albUrl = terraform -chdir=C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd\terraform output -raw alb_url
Invoke-RestMethod "$albUrl/health"
Invoke-RestMethod "$albUrl/api/info"
```

---

## 4. Branching Strategy & Release Demonstration (v1.0.0 → v2.0.0)

### Step A — Create a Feature Branch and Merge to `develop`

```powershell
cd C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd
git checkout develop
git checkout -b feature/release-v2
```

Update `"version": "2.0.0"` in `app/package.json` (and run `npm --prefix app install --package-lock-only` if updating lockfile, then `npm --prefix app test`).

```powershell
git add app/package.json app/package-lock.json
git commit -m "feat: bump application version to 2.0.0"
git push -u origin feature/release-v2
```

1. On GitHub, open a **Pull Request** from `feature/release-v2` → `develop` and merge it.
2. Pull `develop`, verify tests, and open a **Pull Request** from `develop` → `main` and merge it:

```powershell
git checkout develop
git pull origin develop
```

(Or merge via GitHub PR `develop` → `main` so you can capture PR screenshots for Criterion 1!)

### Step B — Observe Pipeline Execution & Manual Approval

1. Merging to `main` automatically triggers **AWS CodePipeline (`DeployVision-pipeline`)**.
2. **Source** pulls the commit via CodeConnections.
3. **Build** runs `npm ci`, `npm test`, packages `dist/`, and stores the artifact in S3 (`deployvision-artifacts-...`).
4. **Approval** pauses at `Approve_Production_Release`.
   - **Demonstrate Rejection First (Criterion 4):** Click **Review → Reject** with comment `"Testing manual rejection gate"`. Confirm CodeDeploy does **not** run and production stays on `v1.0.0`.
   - **Demonstrate Approval:** Click **Release change** (or trigger a new pipeline run), wait at **Approval**, inspect the custom approval summary, and click **Review → Approve**.

### Step C — Verify Blue-Green Traffic Switch to v2.0.0

1. Open **AWS CodeDeploy → Deployments** and watch `DeployVision-blue-green-dg`:
   - Step 1: Replacement GREEN Auto Scaling fleet provisioned (`COPY_AUTO_SCALING_GROUP`).
   - Step 2: Lifecycle hooks run (`ApplicationStop` → `ValidateService`).
   - Step 3: GREEN instances register and pass ALB `/health` checks.
   - Step 4: ALB HTTP `:80` listener shifts traffic to the new target group.
   - Step 5: Old BLUE fleet terminates after the 5-minute wait window.
2. Verify live production traffic:

```powershell
Invoke-RestMethod "$albUrl/api/info"
```

Confirm `"version": "2.0.0"`, `"environment": "GREEN"`, and a new EC2 `"hostname"`.

---

## 5. Cleanup After Demonstration (Protect ~$100 Budget)

> [!CAUTION]
> Remember that 2 NAT Gateways (`~$0.09/hr`), ALB (`~$0.0225/hr`), and EC2 (`~$0.0112/hr`) accrue hourly charges. Tear down non-persistent demo infrastructure promptly after completing your evaluation and screenshots!

```powershell
cd C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd\terraform
terraform destroy
```

If S3 bucket deletion is blocked because `force_destroy = false` and objects remain in `deployvision-artifacts-...`, empty versioned objects in S3 first or keep/remove only what you intend to clean up. Note: never run `terraform destroy` before capturing all required console screenshots and CLI outputs.
