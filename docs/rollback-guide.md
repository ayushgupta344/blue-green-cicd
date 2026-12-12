# Rollback Guide — DeployVision

DeployVision supports both **automated rollback** (during a failed deployment) and **manual rollback** (reverting a completed deployment to a previous known-good release).

---

## 1. Scenario A — Automated Rollback on Failed Deployment

The CodeDeploy deployment group (`DeployVision-blue-green-dg`) is configured with:

```hcl
auto_rollback_configuration {
  enabled = true
  events  = ["DEPLOYMENT_FAILURE"]
}
```

### How to Trigger a Controlled Deployment Failure (For Demo)

Option 1 — **Failing Unit Test (CodeBuild Gate):**
- Break an assertion in `app/tests/app.test.js` on a feature branch → PR → `main`.
- Observe CodeBuild fail at `npm test`. Pipeline stops before Manual Approval and before touching production.

Option 2 — **Failing Health Check on Replacement Fleet (CodeDeploy Rollback):**
1. On a branch merged to `main`, temporarily make `/health` return HTTP `503` (for example, in `app/server.js` or a test branch while keeping unit tests mocked/adjusted, or make `validate_service.sh` fail on `/health`).
2. Approve the pipeline so CodeDeploy provisions the replacement fleet.
3. `ValidateService` (`scripts/validate_service.sh`) receives non-200 from `/health` and exits `1`.
4. CodeDeploy marks the deployment **Failed**, **never switches ALB traffic**, terminates the unhealthy replacement fleet, and keeps 100% of production traffic healthy on the existing fleet.

---

## 2. Scenario B — Manual Rollback to Previous Working Revision (`v2.0.0` → `v1.0.0`)

Because `buildspec.yml` saves immutable versioned zip archives in S3 (`s3://<artifact-bucket>/releases/deployvision-1.0.0-<sha>.zip`) and S3 versioning is enabled, you can roll back directly via AWS CodeDeploy or Git:

### Method 1 — CodeDeploy Re-Deployment of Known-Good S3 Revision (Fastest)

1. List available release archives in S3:

```powershell
$bucket = terraform -chdir=C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd\terraform output -raw artifact_bucket_name
aws s3 ls "s3://$bucket/releases/" --region ap-south-1
```

2. Trigger a Blue-Green rollback deployment in CodeDeploy pointing to the `1.0.0` archive:

```powershell
aws deploy create-deployment `
  --application-name DeployVision-app `
  --deployment-group-name DeployVision-blue-green-dg `
  --s3-location "bucket=$bucket,key=releases/deployvision-1.0.0-<SHORT_SHA>.zip,bundleType=zip" `
  --description "Rollback to known-good v1.0.0" `
  --region ap-south-1
```

3. Monitor the CodeDeploy deployment until status is `Succeeded`:

```powershell
aws deploy list-deployments --application-name DeployVision-app --deployment-group-name DeployVision-blue-green-dg --region ap-south-1
aws deploy get-deployment --deployment-id <DEPLOYMENT_ID> --region ap-south-1
```

### Method 2 — Git Revert + CodePipeline (Auditable GitOps Rollback)

```powershell
cd C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd
git checkout develop
git revert <BAD_COMMIT_SHA> --no-edit
git push origin develop
```

Open a PR `develop` → `main`, merge, and approve in CodePipeline.

---

## 3. Mandatory Post-Rollback Verification

Never claim rollback succeeded without verifying all three checks:

1. **Application Version & Color:**

```powershell
$albUrl = terraform -chdir=C:\Users\ayush\OneDrive\Desktop\DevopsESE\blue-green-cicd\terraform output -raw alb_url
Invoke-RestMethod "$albUrl/api/info"
Invoke-RestMethod "$albUrl/health"
```

Confirm `version` is `1.0.0` and `status` is `healthy`.

2. **ALB Listener & Target Health:**

```powershell
aws elbv2 describe-target-health --target-group-arn <ACTIVE_TG_ARN> --region ap-south-1
```

Confirm target `State` is `healthy`.

3. **CodeDeploy Deployment History:**

```powershell
aws deploy list-deployments --application-name DeployVision-app --deployment-group-name DeployVision-blue-green-dg --region ap-south-1
```
