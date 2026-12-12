# DeployVision — Comprehensive College Viva & Interview Preparation Guide

---

## Part 1: 2-Minute Project Introduction (Elevator Pitch)

> "Good morning/afternoon, sir/ma'am. My project is **DeployVision**, a production-style automated **Blue-Green CI/CD Deployment Platform** built on **AWS** using **Terraform** and **Node.js/Express**.
>
> In traditional deployments, updating an application directly on a live server causes downtime, and if a bug slips through, rolling back is slow and risky. DeployVision solves this by automating the entire release lifecycle from GitHub to AWS.
>
> Whenever code is merged through our branching workflow—`feature/*` to `develop` to `main`—**AWS CodePipeline** triggers automatically via **AWS CodeConnections**. **AWS CodeBuild** runs `npm ci` and automated unit tests (`npm test`), fails fast if any test breaks, and packages a versioned artifact into **Amazon S3** without `node_modules`. Next, the pipeline pauses at a **Manual Approval gate** for human verification. Once approved, **AWS CodeDeploy** executes a genuine **Blue-Green deployment**: it clones our Auto Scaling Group in private subnets to launch a fresh **GREEN** EC2 fleet, runs lifecycle hooks (`ApplicationStop` through `ValidateService`), verifies HTTP `200` on `/health` via an **Application Load Balancer**, atomically shifts 100% of production traffic to the new target group, and keeps the old **BLUE** fleet briefly for rapid rollback before terminating it.
>
> All infrastructure is defined modularly in **Terraform**, EC2 instances run in private subnets with **IMDSv2**, **no public SSH** (managed via **AWS Systems Manager**), and logs and alarms are centralized in **Amazon CloudWatch**."

---

## Part 2: 5-Minute Architectural Explanation

1. **Problem & Motivation (30s):** Explain why in-place updates cause downtime, configuration drift, and risky rollbacks, and how Blue-Green + IaC + CI/CD solves all three.
2. **Source Control & Branching (45s):** Explain `feature/*` → Pull Request → `develop` (integration) → Pull Request → `main` (production trigger). Mention `.gitignore` protecting `.tfstate`, `.env`, and `node_modules`.
3. **CI Stage — CodeBuild & S3 (60s):** Explain `buildspec.yml`: Node 22 runtime, `npm ci`, `npm test`, packaging `app/` + `appspec.yml` + `scripts/*.sh` + `build-metadata.env` into `dist/`, storing encrypted (`AES256`) and versioned zip artifacts in S3 (`deployvision-artifacts-...`).
4. **Approval Gate (30s):** Explain CodePipeline Manual Approval stage + SNS notification + why rejecting blocks bad releases before touching production.
5. **Infrastructure & Networking (60s):** Explain Multi-AZ VPC (`10.20.0.0/16`) in `ap-south-1`: public subnets hold ALB + 2 NAT Gateways; private subnets hold EC2 ASG instances (`t3.micro`, AL2023) with no public IPs and no port 22.
6. **Blue-Green Deployment & Rollback (60s):** Explain CodeDeploy `COPY_AUTO_SCALING_GROUP` + `target_group_pair_info` (`blue-tg` and `green-tg`) + `systemd` + `ValidateService` + ALB listener switching + automatic rollback on failure and manual rollback to S3 release zip.
7. **Security, Observability & Cost (35s):** Mention least-privilege IAM roles, IMDSv2, SSM Session Manager, CloudWatch Logs/Alarms, and ~$100 budget awareness (2 NAT Gateways cost ~$0.09/hr).

---

## Part 3: 10-Minute Live Demonstration Script

| Minute | Step | What to Show | Expected Result |
|---|---|---|---|
| 0:00–1:30 | **Architecture & Terraform** | Show `terraform/main.tf`, modules, `terraform output` (`alb_url`) | Explain existing foundation + new CI/CD modules, 0 drift |
| 1:30–3:00 | **Live BLUE v1.0.0** | Open `alb_url` in browser + curl `/api/info` and `/health` | Dashboard shows `BLUE`, `Version 1.0.0`, `HEALTHY` |
| 3:00–4:30 | **Git Workflow & CI** | Show `feature/*` → PR → `develop` → `main` on GitHub; open CodePipeline + CodeBuild logs | `npm test` (6/6) passes, release zip saved in S3 |
| 4:30–5:30 | **Manual Approval Gate** | Show pipeline paused at `Approve_Production_Release`; explain rejection test, then click **Approve** | Pipeline transitions to CodeDeploy |
| 5:30–7:30 | **Blue-Green Swap** | Open CodeDeploy deployment events + EC2 Auto Scaling Groups + ALB Target Groups | Replacement GREEN ASG launches, passes `/health`, ALB switches to Green TG |
| 7:30–8:30 | **Verify GREEN v2.0.0** | Refresh `alb_url` in browser | Card turns green (`GREEN`), shows `Version 2.0.0` & new EC2 hostname |
| 8:30–10:00 | **Rollback & Logs** | Show failed/rollback CodeDeploy run or trigger `create-deployment` for `v1.0.0`; show CloudWatch logs & alarms | Traffic safely returns to `v1.0.0` with HTTP 200 |

---

## Part 4: 30 Core Viva Topics (Deep-Dive Reference)

### 1. Project Introduction
- **Explanation:** DeployVision is an end-to-end automated software delivery platform on AWS that builds, tests, approves, and deploys a Node.js web app with zero downtime.
- **In This Project:** Combines GitHub, CodeConnections, CodePipeline, CodeBuild, S3, CodeDeploy, ALB, EC2 ASG, CloudWatch, and Terraform.
- **Why Chosen:** Mirrors real enterprise DevOps release workflows rather than a toy single-EC2 script.
- **Example:** Pushing `v2.0.0` to `main` automatically builds, tests, waits for human approval, spins up new servers, checks health, and switches traffic.
- **Examiner Question:** *What problem does DeployVision solve in one sentence?*
- **Strong Answer:** "It eliminates deployment downtime and manual server errors by automating testing, approval gating, and zero-downtime Blue-Green traffic switching via Infrastructure as Code."

### 2. Problem Statement
- **Explanation:** Manual SSH deployments cause downtime, lack automated test gates, drift from documentation, and make rollbacks slow.
- **In This Project:** Addressed via immutable S3 artifacts, automated `npm test` in CodeBuild, SSM instead of SSH, and CodeDeploy Blue-Green replacement fleets.
- **Why Chosen:** Every production outage from bad deploys stems from missing automation, missing tests, or in-place mutation.
- **Example:** If someone breaks `/health` or a test, CodeBuild or CodeDeploy stops before user traffic is affected.
- **Examiner Question:** *Why can't we just SSH into an EC2 instance and run `git pull`?*
- **Strong Answer:** "Running `git pull` directly mutates a live server, skips automated test gates, causes downtime during restarts, doesn't scale across Auto Scaling instances, and creates configuration drift."

### 3. Why This Project Is Useful
- **Explanation:** Demonstrates production-grade cloud engineering: multi-AZ networking, automated CI/CD, security hardening, observability, and cost control.
- **In This Project:** Satisfies all five real-world DevOps pillars: SCM branching, CI testing/artifacts, CD Blue-Green, approval governance, and verified rollback.
- **Why Chosen:** Prepares engineers for real AWS/DevOps roles where zero-downtime delivery is mandatory.
- **Example:** E-commerce or banking apps cannot go offline at 2 PM to deploy a bugfix; Blue-Green makes releases invisible to end users.
- **Examiner Question:** *How is this useful beyond a college demo?*
- **Strong Answer:** "The exact same architecture—CodePipeline, CodeBuild, CodeDeploy Blue-Green, private subnets behind an ALB—is used in enterprise production environments with minimal additions like HTTPS/ACM."

### 4. Why Blue-Green Deployment?
- **Explanation:** Maintains two identical production slots (Blue = live, Green = new release); traffic switches only after Green is proven healthy.
- **In This Project:** Implemented via `aws_codedeploy_deployment_group` (`Server` platform, `BLUE_GREEN`, `WITH_TRAFFIC_CONTROL`, `COPY_AUTO_SCALING_GROUP`) using `target_group_info` with the ALB target group (`deployvision-blue-tg` + standby `deployvision-green-tg`). (Note: AWS CodeDeploy uses `target_group_info` for EC2/Server Blue-Green and reserves `target_group_pair_info` exclusively for ECS Blue-Green.)
- **Why Chosen:** Gives zero downtime, full pre-cutover validation, and instant fallback if issues appear.
- **Example:** `v1.0.0` serves users on Blue while `v2.0.0` boots and passes `/health` on the replacement Green ASG before a single user sees `v2.0.0`.
- **Examiner Question:** *What makes your Blue-Green implementation genuine rather than a UI trick?*
- **Strong Answer:** "CodeDeploy actually provisions a separate replacement EC2 Auto Scaling Group, executes all lifecycle hooks, validates HTTP 200 on `/health` via the ALB target group, shifts traffic to the new instances, and only then drains and terminates the old fleet."

### 5. Blue-Green vs Rolling vs Canary Deployment
- **Explanation:**
  - *Rolling:* Updates instances one batch at a time in the same fleet (mixes old & new versions temporarily; slower rollback).
  - *Canary:* Sends a small percentage (e.g., 10%) of traffic to the new version first, then shifts 100%.
  - *Blue-Green:* Spins up a complete parallel environment, tests it, then switches 100% of traffic atomically.
- **In This Project:** Uses `CodeDeployDefault.AllAtOnce` Blue-Green traffic shifting between two ALB target groups.
- **Why Chosen:** Cleanest version isolation (never mixes v1 and v2 in the same user session) and clear demonstration for evaluation.
- **Example:** During v1→v2 swap, users never hit v1 on one request and v2 on refresh.
- **Examiner Question:** *When would you choose Canary over Blue-Green?*
- **Strong Answer:** "When you want to observe real user behavior and error metrics on 5–10% of production traffic before risking 100% of users, whereas Blue-Green is ideal for clean atomic cutovers."

### 6. Why EC2 Instead of ECS or EKS?
- **Explanation:** EC2 gives direct control over OS, `systemd`, CodeDeploy agent, and Linux networking; ECS/EKS abstract servers into containers/Kubernetes.
- **In This Project:** Amazon Linux 2023 EC2 instances managed by Launch Template + Auto Scaling Group + `systemd`.
- **Why Chosen:** Demonstrates fundamental AWS infrastructure (VPC, IAM instance profiles, ASG, ALB, systemd, CodeDeploy hooks) clearly without Kubernetes overhead or EKS control-plane cost ($0.10/hr).
- **Example:** Installing Node 22 and `codedeploy-agent` in `user_data` and checking logs via SSM teaches core Linux + AWS mechanics.
- **Examiner Question:** *Would you migrate this to ECS later, and why?*
- **Strong Answer:** "Yes, for microservices or faster scaling, ECS Fargate removes OS patching and speeds up container startup from minutes to seconds while keeping the same ALB Blue-Green concept."

### 7. Why Application Load Balancer (ALB)?
- **Explanation:** Layer-7 (HTTP/HTTPS) load balancer that routes traffic to healthy targets based on HTTP health checks.
- **In This Project:** `deployvision-alb` in public subnets listens on port `80` and forwards to `deployvision-blue-tg` or `deployvision-green-tg` on port `3000`.
- **Why Chosen:** CodeDeploy Blue-Green natively integrates with ALB target group pairs and HTTP health checks (`/health`).
- **Example:** Even if EC2 instance IPs change on every Blue-Green swap, users always connect to the single stable ALB DNS name.
- **Examiner Question:** *Why ALB instead of Classic Load Balancer or Network Load Balancer?*
- **Strong Answer:** "ALB operates at Layer 7 so it can run HTTP `/health` checks expecting status 200 and natively supports CodeDeploy Blue-Green target group pair listener switching."

### 8. Why Auto Scaling Group (ASG)?
- **Explanation:** Automatically maintains desired EC2 capacity across Availability Zones and replaces failed instances.
- **In This Project:** `DeployVision-asg` (`min=1`, `desired=1`, `max=2`) spans `private_a` and `private_b`.
- **Why Chosen:** Required by CodeDeploy's `COPY_AUTO_SCALING_GROUP` provisioning mode and ensures self-healing if an EC2 instance crashes.
- **Example:** During deployment, CodeDeploy automatically clones the ASG to create the Green fleet without manual instance creation.
- **Examiner Question:** *What happens to the original ASG after a Blue-Green deployment succeeds?*
- **Strong Answer:** "CodeDeploy creates a new replacement ASG for the Green fleet, updates the deployment group to point to it, and terminates the original Blue ASG after the 5-minute wait window."

### 9. What Is a Launch Template?
- **Explanation:** Versioned blueprint specifying AMI, instance type, security groups, IAM instance profile, EBS volume, metadata options, and `user_data`.
- **In This Project:** `aws_launch_template.app` uses AL2023 AMI from SSM, `t3.micro`, IMDSv2 required, encrypted `16 GB gp3`, and `user_data.sh.tftpl`.
- **Why Chosen:** Launch Configurations are legacy/deprecated; Launch Templates support IMDSv2, `gp3`, and clean versioning.
- **Example:** Updating `user_data` creates a new Launch Template version automatically while ASG references `$Latest`.
- **Examiner Question:** *Why do you look up the AL2023 AMI via SSM Parameter Store instead of hardcoding an AMI ID?*
- **Strong Answer:** "AMI IDs are region-specific and become outdated as AWS releases security patches; reading `/aws/service/ami-amazon-linux-latest/...` always resolves the latest patched AMI for `ap-south-1`."

### 10. How CodeDeploy Works
- **Explanation:** Deployment service that coordinates software installation across EC2 fleets using an agent running on each instance and an `appspec.yml` instruction file.
- **In This Project:** `DeployVision-app` (`Server` platform) and `DeployVision-blue-green-dg` (`BLUE_GREEN`, `WITH_TRAFFIC_CONTROL`).
- **Why Chosen:** Automates fleet cloning, sequential hook execution, ALB target registration, traffic cutover, and rollback.
- **Example:** `codedeploy-agent` polls AWS over HTTPS (via NAT Gateway), downloads the S3 zip, and executes our bash scripts.
- **Examiner Question:** *Does CodeDeploy push files to EC2 over SSH?*
- **Strong Answer:** "No—the CodeDeploy agent installed on each EC2 instance polls the AWS CodeDeploy service outbound over HTTPS and pulls the artifact from S3 using the EC2 IAM role."

### 11. What Is an AppSpec File?
- **Explanation:** YAML file (`appspec.yml`) at the root of the deployment archive telling CodeDeploy *where* to copy files and *which* lifecycle scripts to run.
- **In This Project:** Copies `/app` to `/opt/deployvision/app` with `OVERWRITE` and maps all 5 lifecycle hooks to `scripts/*.sh`.
- **Why Chosen:** Mandatory contract between CodeBuild's output package and CodeDeploy's EC2 agent.
- **Example:** Setting `file_exists_behavior: OVERWRITE` prevents deployment failure when updating existing files on bootstrapped instances.
- **Examiner Question:** *Where must `appspec.yml` be placed in the S3 artifact?*
- **Strong Answer:** "At the exact root directory of the deployment archive; otherwise CodeDeploy immediately fails with `AppSpec file not found`."

### 12. CodeDeploy Lifecycle Hooks
- **Explanation:** Ordered stages during deployment: `ApplicationStop` → `BeforeInstall` → `Install` → `AfterInstall` → `ApplicationStart` → `ValidateService`.
- **In This Project:** Implemented in `scripts/{stop_application,before_install,install_dependencies,start_application,validate_service}.sh`.
- **Why Chosen:** Separates stopping old processes, preparing OS/dirs, installing `npm` dependencies, configuring `systemd`, and verifying `/health`.
- **Example:** `validate_service.sh` retries `http://127.0.0.1:3000/health` 15 times; if it exits `1`, CodeDeploy aborts before shifting ALB traffic.
- **Examiner Question:** *Why does `stop_application.sh` use `if systemctl is-active` instead of failing if the service isn't running?*
- **Strong Answer:** "On a fresh replacement EC2 instance, `deployvision.service` might not be active yet; making `ApplicationStop` idempotent ensures new fleets don't fail."

### 13. How CodeBuild Works
- **Explanation:** Fully managed serverless build service that spins up an ephemeral Docker container, runs commands in `buildspec.yml`, logs to CloudWatch, and outputs artifacts.
- **In This Project:** `DeployVision-build` uses `aws/codebuild/amazonlinux-x86_64-standard:5.0` (`BUILD_GENERAL1_SMALL`).
- **Why Chosen:** Zero build servers to patch/maintain, pay-per-build-minute, and native CodePipeline + S3 integration.
- **Example:** Runs `npm ci` and `npm test`; if a single test fails, CodeBuild exits non-zero and stops the pipeline.
- **Examiner Question:** *Why use `npm ci` instead of `npm install` in CodeBuild?*
- **Strong Answer:** "`npm ci` installs exact dependency versions from `package-lock.json`, deletes any stale `node_modules`, and fails if `package.json` and `package-lock.json` are out of sync—ensuring reproducible builds."

### 14. What Is `buildspec.yml`?
- **Explanation:** YAML manifest defining CodeBuild phases (`install`, `pre_build`, `build`, `post_build`) and `artifacts`.
- **In This Project:** Installs Node 22, runs `npm ci` + `npm test`, copies app + `appspec.yml` + `scripts/` into `dist/` (without `node_modules/`), strips Windows `\r`, generates `build-metadata.env`, and uploads a versioned zip to S3 `releases/`.
- **Why Chosen:** Keeps build logic version-controlled alongside application code.
- **Example:** Running `sed -i 's/\r$//'` in `buildspec.yml` prevents Windows CRLF line-ending errors when bash scripts run on Linux EC2.
- **Examiner Question:** *Why exclude `node_modules/` from the CodeBuild artifact?*
- **Strong Answer:** "Excluding `node_modules/` keeps the S3 artifact tiny and avoids OS/architecture binary mismatches; `install_dependencies.sh` runs `npm ci --omit=dev` cleanly on the target Amazon Linux 2023 host."

### 15. How CodePipeline Works
- **Explanation:** Managed continuous delivery orchestrator connecting Source, Build, Approval, and Deploy stages via S3 artifact passing.
- **In This Project:** `DeployVision-pipeline` (`V2`) has 4 stages: `Source` (CodeConnections GitHub) → `Build` (CodeBuild) → `Approval` (Manual) → `Deploy` (CodeDeploy).
- **Why Chosen:** Automates handoffs across AWS services and provides visual stage-by-stage auditability.
- **Example:** Merging a PR into `main` triggers Source → Build → pauses at Approval → Deploy on human click.
- **Examiner Question:** *How do artifacts pass from CodeBuild to CodeDeploy in CodePipeline?*
- **Strong Answer:** "CodePipeline automatically uploads CodeBuild's `BuildArtifact` zip to the encrypted S3 artifact bucket and passes that S3 location to CodeDeploy's `Deploy` action."

### 16. Why Manual Approval Is Needed
- **Explanation:** A human governance gate between CI testing and production deployment.
- **In This Project:** `Approve_Production_Release` action (`provider = "Manual"`) with `CustomData` instructions and SNS notification topic.
- **Why Chosen:** Automated tests validate code correctness, but production releases also require change-window control, stakeholder sign-off, and compliance audit trails.
- **Example:** Rejecting the approval immediately halts the pipeline so the tested artifact stays in S3 without touching live servers.
- **Examiner Question:** *If unit tests already pass, why add a Manual Approval step?*
- **Strong Answer:** "Continuous Delivery keeps every build deployable, while a manual gate lets humans verify release timing, change notes, and business readiness before shifting production traffic."

### 17. How S3 Stores Artifacts
- **Explanation:** Object storage holding source bundles, build artifacts, and immutable versioned release zips.
- **In This Project:** Existing bucket `deployvision-artifacts-22e06c85d982cc7b7e90841ba0` with versioning enabled, SSE-S3 `AES256`, public access blocked, `BucketOwnerEnforced`, and 30-day noncurrent version expiration.
- **Why Chosen:** Durable, inexpensive, encrypted storage that integrates natively with CodePipeline, CodeBuild, and CodeDeploy.
- **Example:** Every release produces `releases/deployvision-<version>-<sha>.zip` enabling instant rollback to any prior revision.
- **Examiner Question:** *Why enable S3 Versioning on the artifact bucket?*
- **Strong Answer:** "Versioning preserves older artifact revisions even if an object key is overwritten, protecting rollback capability and audit history."

### 18. How Terraform Works
- **Explanation:** Declarative Infrastructure as Code (IaC) tool that compares desired `.tf` configuration against state and real AWS APIs to plan and apply changes safely.
- **In This Project:** Terraform `1.16.1` with AWS Provider `6.75.0` provisions all networking, IAM, ALB, compute, CI/CD, and CloudWatch resources.
- **Why Chosen:** Reproducible, version-controlled, previewable via `terraform plan`, and easily torn down via `terraform destroy` to save student budget.
- **Example:** Running `terraform plan` showed `19 to add, 0 to change, 0 to destroy`—proving existing VPC/NAT/S3 resources wouldn't be touched.
- **Examiner Question:** *What is the difference between `terraform plan` and `terraform apply`?*
- **Strong Answer:** "`terraform plan` is a read-only dry run showing what will be created, modified, or destroyed; `terraform apply` executes those API calls and updates the state file."

### 19. What Is Terraform State?
- **Explanation:** JSON file (`terraform.tfstate`) mapping Terraform resource blocks to real AWS resource IDs and attributes.
- **In This Project:** Local `terraform.tfstate` (excluded from Git via `.gitignore`, with an external backup) tracks both the foundation resources and the newly added CI/CD resources.
- **Why Chosen:** Without state, Terraform wouldn't know which AWS VPC or IAM role it already created and would try to recreate or conflict with them.
- **Example:** State stores `vpc-033a9b85a1c8b609b` so new modules attach ALB and subnets directly to the existing VPC.
- **Examiner Question:** *Why must `terraform.tfstate` NEVER be committed to GitHub?*
- **Strong Answer:** "State files can contain sensitive metadata/secrets, cause merge conflicts across developers, and expose internal infrastructure IDs; production teams store state remotely in encrypted S3 with locking."

### 20. Why Terraform Modules?
- **Explanation:** Reusable directories grouping related resources (`inputs` via `variables.tf`, `resources` in `main.tf`, `outputs` in `outputs.tf`).
- **In This Project:** Separate modules for `iam`, `s3`, `security`, `load-balancer`, `compute`, `codedeploy`, `codebuild`, `codepipeline`, and `observability`.
- **Why Chosen:** Enforces separation of concerns, readability, and reusability across environments (`dev`/`prod`).
- **Example:** `compute` consumes `blue_target_group_arn` from `load-balancer` outputs and `ec2_instance_profile_name` from `iam` outputs cleanly.
- **Examiner Question:** *Why did you keep existing VPC resources in root `main.tf` instead of moving them into `modules/networking/`?*
- **Strong Answer:** "Because those resources were already live in `terraform.tfstate` under root addresses; keeping them there avoided risky state moves or accidental destruction/recreation of live NAT Gateways and VPCs."

### 21. IAM Roles and Least Privilege
- **Explanation:** Temporary identity credentials assumed by AWS services/instances (no hardcoded access keys), scoped to only required actions and resources.
- **In This Project:** Four separate roles: `DeployVision-ec2-role`, `DeployVision-codebuild-role`, `DeployVision-codedeploy-role`, `DeployVision-codepipeline-role`.
- **Why Chosen:** Follows AWS security best practice—compromising an EC2 instance doesn't grant CodePipeline or billing admin access.
- **Example:** EC2 only gets S3 `GetObject`/`ListBucket` on the artifact bucket, CloudWatch Logs on `/deployvision/*`, SSM core, and read-only ELB describe permissions.
- **Examiner Question:** *Why use an IAM Instance Profile on EC2 instead of putting AWS access keys in `.env`?*
- **Strong Answer:** "IAM instance profiles issue short-lived, auto-rotating credentials via IMDSv2, eliminating static secret leaks in Git or disk."

### 22. VPC and Subnet Architecture
- **Explanation:** Isolated virtual network (`10.20.0.0/16`) split into public subnets (internet-routable) and private subnets (isolated) across two Availability Zones.
- **In This Project:** `public_a` (`10.20.1.0/24`), `public_b` (`10.20.2.0/24`), `private_a` (`10.20.11.0/24`), `private_b` (`10.20.12.0/24`).
- **Why Chosen:** Prevents direct internet exposure of application servers while keeping the ALB highly available across AZs.
- **Example:** Even if someone scans public IPs, our EC2 instances have none and reject direct traffic on port 3000.
- **Examiner Question:** *Why do we need at least two subnets in different Availability Zones for an ALB?*
- **Strong Answer:** "AWS requires Application Load Balancers to span at least two AZs for high availability and automatic failover if one data center zone experiences an outage."

### 23. NAT Gateway vs Internet Gateway
- **Explanation:**
  - *Internet Gateway (IGW):* Bidirectional public access for resources with public IPs (like the ALB and NAT Gateways).
  - *NAT Gateway:* One-way outbound internet access for private subnet instances without exposing them to inbound internet connections.
- **In This Project:** 1 IGW attached to VPC; 2 NAT Gateways (one per public subnet) serving `private_a` and `private_b` route tables.
- **Why Chosen:** Private EC2 instances must reach `rpm.nodesource.com`, `npm` registry, and AWS S3/CodeDeploy endpoints outbound without being publicly reachable inbound.
- **Example:** When `install_dependencies.sh` runs `npm ci --omit=dev` inside a private subnet, traffic exits through the AZ's NAT Gateway.
- **Examiner Question:** *What would break if we deleted the NAT Gateways while keeping EC2 in private subnets?*
- **Strong Answer:** "EC2 instances couldn't download OS updates, Node.js, `npm` packages, or CodeDeploy agent from S3/internet unless VPC Endpoints were configured for every AWS service and a private npm mirror existed."

### 24. Security Groups
- **Explanation:** Stateful virtual firewalls controlling inbound and outbound traffic at the instance/ENI level.
- **In This Project:** `DeployVision-alb-sg` allows TCP `80` from `0.0.0.0/0`; `DeployVision-app-sg` allows TCP `3000` **only from `DeployVision-alb-sg`** (security group chaining).
- **Why Chosen:** Even inside the VPC, nothing can hit port `3000` directly except the ALB, and port `22` (SSH) is completely closed.
- **Example:** Trying to `curl` an EC2 private IP on port `3000` from another subnet fails unless traffic comes through the ALB.
- **Examiner Question:** *How do you administer EC2 instances if SSH port 22 is closed?*
- **Strong Answer:** "Through AWS Systems Manager Session Manager, which opens an audited shell session over outbound HTTPS using the `AmazonSSMManagedInstanceCore` IAM role—zero open inbound ports or bastion hosts required."

### 25. Health Checks
- **Explanation:** Automated probes verifying that an application is alive and ready before receiving production traffic.
- **In This Project:** Express exposes `/health` (returns 200 `{status:"healthy"}` or 503 if `APP_HEALTH_FAIL=true`) and `/ready`; checked both by `scripts/validate_service.sh` and ALB Target Groups (`interval=15s`, `healthy_threshold=2`, `unhealthy_threshold=2`).
- **Why Chosen:** Prevents broken or half-booted servers from receiving user traffic.
- **Example:** Returning 503 on `/health` blocks `ValidateService` and triggers automatic CodeDeploy rollback.
- **Examiner Question:** *Why have both `/health` (liveness) and `/ready` (readiness)?*
- **Strong Answer:** "Liveness checks whether the process is up and not deadlocked, while readiness indicates the app has finished initialization and is ready to serve traffic; separating them follows cloud-native best practices."

### 26. CloudWatch
- **Explanation:** AWS observability service collecting logs, metrics, and alarms.
- **In This Project:** Two Log Groups (`/aws/codebuild/DeployVision-build` and `/deployvision/development/application` fed by CloudWatch Agent for `app.log`, `deploy.log`, `codedeploy-agent.log`) plus 3 CloudWatch Alarms (`UnHealthyHostCount` on Blue/Green TGs and `HTTPCode_Target_5XX_Count`) wired to SNS.
- **Why Chosen:** Centralizes ephemeral EC2 logs (since Blue instances get terminated!) and alerts on unhealthy targets.
- **Example:** Even after CodeDeploy terminates the old Blue EC2 fleet, its deployment and app logs remain searchable in CloudWatch for 14 days.
- **Examiner Question:** *Why is centralized CloudWatch logging especially critical in a Blue-Green architecture?*
- **Strong Answer:** "Because Blue-Green automatically terminates old EC2 instances after a swap; without shipping logs to CloudWatch, debugging a failed or terminated instance's local logs would be impossible."

### 27. Rollback Mechanisms
- **Explanation:** Reverting production traffic to a known-good version automatically on deployment failure or manually after a bad release.
- **In This Project:** `auto_rollback_configuration` (`DEPLOYMENT_FAILURE`) for automated rollback + immutable S3 release zips (`releases/deployvision-1.0.0-<sha>.zip`) & `git revert` for manual rollback.
- **Why Chosen:** Guarantees fast Mean Time to Recovery (MTTR) under both pre-cutover and post-cutover failures.
- **Example:** If `v2.0.0` has a post-release bug, running `aws deploy create-deployment` with the `v1.0.0` S3 archive restores `1.0.0` via a clean Blue-Green swap.
- **Examiner Question:** *How is Blue-Green rollback safer than running `git checkout` on a live server?*
- **Strong Answer:** "Blue-Green rollback either keeps the untouched Blue fleet running (zero change) or provisions a fresh healthy fleet from an immutable S3 zip, avoiding corrupted dependencies or partial rollbacks."

### 28. High Availability
- **Explanation:** Designing infrastructure to survive Availability Zone, instance, or deployment failures without downtime.
- **In This Project:** Multi-AZ ALB (`ap-south-1a` + `ap-south-1b`), Multi-AZ private subnets + NAT Gateways, ASG across both AZs, and Blue-Green deployment keeping the old fleet alive until the new fleet is healthy.
- **Why Chosen:** Eliminates single points of failure at both the network and deployment layers.
- **Example:** Setting `desired_capacity = 2` spreads instances across both AZs so even an entire AZ outage keeps the app online.
- **Examiner Question:** *What single point of failure exists if `desired_capacity = 1` for cost saving during a college demo?*
- **Strong Answer:** "With `desired_capacity = 1`, only one EC2 instance runs in steady state; if that instance fails, there is brief recovery time while ASG launches a replacement—setting `desired_capacity = 2` (1 per AZ) achieves full multi-AZ compute HA."

### 29. Deployment Failures and Troubleshooting
- **Explanation:** Systematic root-cause isolation across Pipeline → CodeBuild → CodeDeploy hooks → EC2 systemd → ALB Target Group.
- **In This Project:** Documented in `docs/troubleshooting.md` with exact CloudWatch log groups, `/var/log/deployvision/*`, `journalctl`, and SG/IAM checks.
- **Why Chosen:** DevOps engineers must diagnose failures rapidly using logs and telemetry, not guesswork.
- **Example:** If `ValidateService` fails, checking `/var/log/deployvision/deploy.log` and `app.log` in CloudWatch immediately pinpoints whether port `3000` failed to bind or `/health` returned 503.
- **Examiner Question:** *A CodeDeploy deployment fails during `AllowTraffic`. What do you check first?*
- **Strong Answer:** "Check `DeployVision-codedeploy-role` permissions for `elasticloadbalancing:ModifyListener` and `RegisterTargets`, confirm both target groups are in the same VPC as the ALB, and inspect ALB target health."

### 30. Cost Optimization
- **Explanation:** Balancing production-style architecture with a ~$100 AWS student budget.
- **In This Project:** Single `t3.micro` steady-state EC2 instance, `BUILD_GENERAL1_SMALL` CodeBuild, CodePipeline V2, 14-day CloudWatch log retention, 30-day S3 noncurrent lifecycle expiration, and documented `terraform destroy` cleanup.
- **Why Chosen:** Keeps 2 NAT Gateways for authentic multi-AZ isolation while preventing runaway compute/storage bills.
- **Example:** Running `terraform destroy` right after demoing saves ~$2.70/day from NAT Gateways + ALB + EC2.
- **Examiner Question:** *Which resource in this architecture costs the most per month if left running?*
- **Strong Answer:** "The two NAT Gateways (`~$0.045/hr × 2 ≈ $65/month` before data transfer), followed by the ALB (`~$16/month`)."

---

## Part 5: 120 Viva Questions & Answers

### A. 30 Basic Viva Questions

1. **What is DeployVision?** A Node.js/Express app deployed via an automated Blue-Green CI/CD pipeline on AWS using Terraform.
2. **What is CI vs CD?** CI (Continuous Integration) automates building and testing code merges; CD (Continuous Delivery/Deployment) automates packaging, approval, and releasing to servers.
3. **Which cloud provider and region are used?** AWS, `ap-south-1` (Mumbai).
4. **What web framework does the app use?** Node.js 22 LTS with Express 5.
5. **What endpoints does the app expose?** `/` (dashboard), `/api/info`, `/health`, `/ready`.
6. **What branching model do you follow?** `feature/*` → `develop` → `main` via Pull Requests.
7. **Which branch triggers production CI/CD?** `main`.
8. **What tool provisions the AWS infrastructure?** Terraform (`>= 1.6.0`).
9. **What is AWS CodeConnections?** The AWS service that securely links GitHub repositories to AWS CodePipeline via OAuth/GitHub App without storing personal access tokens in code.
10. **What does AWS CodeBuild do?** Runs `npm ci`, executes `npm test`, packages the app without `node_modules`, and outputs the deployment bundle.
11. **Where are build artifacts stored?** In Amazon S3 (`deployvision-artifacts-...`) with versioning and AES256 encryption.
12. **What is `buildspec.yml`?** The configuration file telling CodeBuild which runtime, commands, and output files to use.
13. **What is `appspec.yml`?** The CodeDeploy manifest specifying file destinations and lifecycle hook scripts.
14. **Which OS runs on the EC2 instances?** Amazon Linux 2023 (AL2023).
15. **What EC2 instance type is used?** `t3.micro`.
16. **Which subnet tier hosts the ALB?** Public subnets (`10.20.1.0/24`, `10.20.2.0/24`).
17. **Which subnet tier hosts the EC2 instances?** Private subnets (`10.20.11.0/24`, `10.20.12.0/24`).
18. **What port does the ALB listen on?** Port `80` (HTTP).
19. **What port does the Node.js app listen on?** Port `3000`.
20. **What keeps the Node.js process running on EC2?** `systemd` (`deployvision.service` with `Restart=always`).
21. **Why is SSH port 22 closed?** To minimize attack surface; administration uses AWS Systems Manager (SSM) Session Manager.
22. **What is a Manual Approval stage?** A CodePipeline pause requiring human confirmation before production deployment begins.
23. **What are the two Target Groups called?** `deployvision-blue-tg` and `deployvision-green-tg`.
24. **What happens if unit tests fail in CodeBuild?** The build fails immediately and the pipeline never reaches approval or deployment.
25. **What happens if `/health` returns 503 during deployment?** `ValidateService` fails and CodeDeploy rolls back without switching ALB traffic.
26. **What is IMDSv2?** Instance Metadata Service Version 2, which requires session tokens to prevent SSRF metadata theft.
27. **Where do CodeBuild and application logs go?** Amazon CloudWatch Logs.
28. **What does `.gitignore` protect?** `node_modules/`, `.env`, `.terraform/`, `*.tfstate*`, `*.tfplan`, `terraform.tfvars`.
29. **What is `terraform validate`?** Checks Terraform syntax and internal configuration consistency locally.
30. **What is `terraform destroy`?** Tears down Terraform-managed AWS resources after the demo to stop billing.

### B. 30 Intermediate Viva Questions

1. **How does CodePipeline trigger automatically when you merge to `main`?** Through the `CodeStarSourceConnection` source action with `DetectChanges = "true"` linked to GitHub webhooks via CodeConnections.
2. **Why does `buildspec.yml` strip `\r` characters using `sed`?** Developing on Windows can introduce CRLF line endings that break Linux `#!/usr/bin/env bash` scripts.
3. **Why does `appspec.yml` specify `file_exists_behavior: OVERWRITE`?** So CodeDeploy cleanly replaces files already written during initial EC2 `user_data` bootstrap without throwing `FileAlreadyExistsException`.
4. **How does `start_application.sh` know whether to display `BLUE` or `GREEN`?** It reads `/etc/deployvision/infra.env`, discovers the ALB DNS name via AWS CLI, queries the currently live `/api/info` endpoint, and sets `DEPLOYMENT_COLOR` to the *opposite* color (`BLUE` ↔ `GREEN`).
5. **Why is `codedeploy-agent` installed at the very end of `user_data.sh.tftpl`?** So CodeDeploy doesn't start running deployment hooks while `dnf` is still installing Node.js or CloudWatch Agent.
6. **Why do we use `lifecycle { ignore_changes = [default_action] }` on `aws_lb_listener`?** Because CodeDeploy mutates the listener's active target group outside Terraform; ignoring changes prevents Terraform from reverting production traffic back to Blue.
7. **Why do we use `lifecycle { ignore_changes = [autoscaling_groups] }` on `aws_codedeploy_deployment_group`?** Because CodeDeploy deletes the initial ASG after a Blue-Green swap and replaces it with a newly named `CodeDeploy_...` ASG.
8. **How does `COPY_AUTO_SCALING_GROUP` work?** CodeDeploy reads the current ASG's Launch Template, subnet list, and capacity, creates a brand-new ASG for the replacement fleet, and waits for instances to pass lifecycle hooks.
9. **What is `deregistration_delay = 30` on the target groups?** How long (30 seconds instead of default 300s) the ALB waits for in-flight requests to finish before deregistering old targets.
10. **What does `AmazonSSMManagedInstanceCore` allow?** Allows EC2 instances to register with AWS Systems Manager for Session Manager shell access without SSH keys.
11. **Why does `DeployVision-codedeploy-role` need `iam:PassRole`?** When CodeDeploy clones an ASG whose Launch Template attaches `DeployVision-ec2-profile`, AWS requires CodeDeploy to have `iam:PassRole` on `DeployVision-ec2-role`.
12. **What is the difference between `BeforeInstall` and `AfterInstall` in our scripts?** `BeforeInstall` prepares directories, verifies Node 22, and cleans old app files; `AfterInstall` runs `npm ci --omit=dev` and configures `deployvision.service`.
13. **Why run `npm ci --omit=dev` on EC2 instead of full `npm ci`?** Production servers don't need devDependencies, reducing disk space and install time.
14. **What does `healthy_threshold = 2` and `interval = 15` mean on ALB health checks?** An instance must return HTTP 200 to `/health` twice in a row (30 seconds) before the ALB marks it healthy.
15. **How does the CloudWatch Agent know which logs to ship?** From `/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json` generated by `user_data`, collecting `app.log`, `deploy.log`, and `codedeploy-agent.log`.
16. **Why does CodeBuild upload a second zip to `releases/` in S3?** CodePipeline stores transient pipeline artifacts with random keys, whereas `releases/deployvision-<version>-<sha>.zip` provides human-readable versioned rollback targets.
17. **What does `BucketOwnerEnforced` on S3 do?** Disables legacy bucket ACLs so the AWS account owns every object uniformly.
18. **Why does the S3 lifecycle rule expire noncurrent versions after 30 days?** Prevents old artifact versions from accumulating indefinitely and increasing storage costs.
19. **What is security group chaining?** Referencing `DeployVision-alb-sg` as the source inside `DeployVision-app-sg` instead of an IP CIDR, so only traffic passing through the ALB can reach port 3000.
20. **Why are there two NAT Gateways instead of one?** High availability across AZs—if `ap-south-1a` fails, instances in `private_b` (`ap-south-1b`) still have outbound internet via `nat_b`.
21. **What does `pipeline_type = "V2"` mean in CodePipeline?** Uses the modern CodePipeline V2 execution engine (per-minute execution pricing after free tier instead of a fixed monthly active pipeline fee).
22. **How does `app/server.js` prevent tests from hanging open on port 3000?** It exports `app` and wraps `app.listen(...)` inside `if (require.main === module)` so `app.test.js` can bind an ephemeral port `0` and close cleanly.
23. **How do you inject commit SHA and version into the running app?** `buildspec.yml` writes `build-metadata.env`, and `start_application.sh` merges it with live ALB color into `/etc/deployvision/app.env` read by `systemd`.
24. **Why attach CloudWatch Alarms to an SNS topic?** So failed ALB health checks or 5xx spikes can immediately notify operators via email or automation.
25. **What does `treat_missing_data = "notBreaching"` do on the alarms?** Prevents an inactive target group (with 0 registered targets after a swap) from triggering false alarms.
26. **What happens if someone approves a pipeline run when `DeployVision-codedeploy-role` lacks `ModifyListener`?** CodeDeploy provisions Green, passes `ValidateService`, then fails during `AllowTraffic` and rolls back.
27. **Why does the Launch Template encrypt EBS (`encrypted = true`) with `gp3`?** Encrypts data at rest by default, and `gp3` offers baseline 3,000 IOPS at lower cost than `gp2`.
28. **How does `terraform.lock.hcl` protect builds?** Pins the exact AWS provider version (`6.75.0`) and checksums so different machines don't pull breaking provider upgrades.
29. **What is `outputs.tf` used for in Terraform?** Exposes key identifiers like `alb_url`, `codepipeline_name`, and `artifact_bucket_name` to users and CLI scripts.
30. **Why set `termination_wait_time_in_minutes = 5`?** Keeps the old Blue fleet alive for 5 minutes after traffic shifts so you can inspect or quickly react before AWS terminates it, while avoiding long-term double billing.

### C. 20 Advanced Viva Questions

1. **Trace the exact packet path when a user opens `http://<alb-dns>/` and clicks refresh.** User DNS resolves ALB public IP → TCP 80 to IGW → ALB (checks `DeployVision-alb-sg`) → ALB listener rule forwards to active TG (`blue-tg` or `green-tg`) → HTTP 3000 to private EC2 ENI (checks `DeployVision-app-sg`) → Express responds → ALB returns HTTP 200 through IGW.
2. **How does CodeDeploy handle Blue-Green if `DeployVision-asg` already had an active scaling policy or multiple AZs?** `COPY_AUTO_SCALING_GROUP` copies subnets, launch template, and capacity; scaling policies/suspended processes can require re-attaching if custom policies exist.
3. **Why did `aws_lb_target_group` use `target_type = "instance"` instead of `"ip"`?** Classic EC2 Auto Scaling Groups register EC2 instance IDs (`instance` mode); `"ip"` is primarily used for ECS `awsvpc` tasks or Lambda/Fargate.
4. **What happens if two developers push to `main` 30 seconds apart in CodePipeline V2?** CodePipeline V2 uses `QUEUED` or `SUPERSEDED` execution mode (default `SUPERSEDED` skips intermediate queued builds at a stage so the latest commit deploys).
5. **Explain how CodeBuild accesses source code without cloning GitHub directly.** CodePipeline pulls the commit via `CodeStarSourceConnection`, zips it into S3 `SourceArtifact`, and grants CodeBuild temporary S3 access to that input artifact.
6. **What is the security risk of `Resource = "*"` on `codebuild_logs`, and how could you tighten it?** Wildcard `*` allows creating/writing to any log group in the account; scoping it to `arn:aws:logs:ap-south-1:507974150141:log-group:/aws/codebuild/DeployVision-*:*` tightens least privilege.
7. **How could you eliminate NAT Gateway costs completely in a hardened enterprise setup?** Replace public internet egress with VPC Interface Endpoints (SSM, CodeDeploy, Logs, ELB, STS), S3 Gateway Endpoint, and an internal npm registry (CodeArtifact) + custom Golden AMI built by Packer/EC2 Image Builder.
8. **Why must `user_data` bootstrap an initial `/health` listener before the very first Blue-Green deployment?** Because the initial ASG is attached to `blue-tg`; if instances don't respond 200 on `/health`, `blue-tg` marks them unhealthy even before CodePipeline runs.
9. **How does `DeploymentReadyOption = CONTINUE_DEPLOYMENT` differ from `STOP_DEPLOYMENT`?** `CONTINUE_DEPLOYMENT` immediately switches traffic as soon as replacement instances are healthy; `STOP_DEPLOYMENT` adds a second CodeDeploy-level wait gate before traffic shifts.
10. **If an Express route throws an unhandled synchronous exception or OOM crash under `systemd`, what happens?** `systemd` (`Restart=always`, `RestartSec=5`) restarts the process automatically within 5 seconds, and ALB health checks temporarily route around the instance if multi-instance.
11. **Why is `http_put_response_hop_limit = 1` important on IMDSv2?** Restricts metadata token TTL hops to 1 so containerized workloads or proxy hops inside an EC2 host cannot steal instance credentials.
12. **How does CodeDeploy know when `ValidateService` failed vs succeeded?** By the Unix exit status of `scripts/validate_service.sh` (`0` = success, non-zero = failure) reported back by `codedeploy-agent` to the CodeDeploy API.
13. **What happens in Terraform state if you run `terraform apply` *after* CodeDeploy has swapped ASGs?** Because `ignore_changes` is set on `aws_autoscaling_group.target_group_arns`, `aws_lb_listener.default_action`, and `aws_codedeploy_deployment_group.autoscaling_groups`, Terraform won't fight CodeDeploy—unless the original ASG was terminated by CodeDeploy, in which case Terraform may note the original ASG is missing and want to recreate it (a classic reason why teams separate long-lived foundation Terraform from runtime ASGs or import/manage ASG lifecycle carefully!).
14. **How would you implement HTTPS end-to-end?** Request an ACM certificate for a Route 53 domain, attach an HTTPS `:443` listener on the ALB with `301` redirect from `:80`, and optionally use TLS between ALB and EC2.
15. **What is connection draining (`deregistration_delay`), and why does it prevent 502 errors during Blue-Green cutover?** It lets existing HTTP keep-alive or in-flight requests on Blue instances finish cleanly while sending all *new* requests to Green.
16. **How could you test Blue-Green traffic shifting with zero downtime during the cutover?** Run a continuous loop `while ($true) { curl -s $albUrl/api/info; Start-Sleep -Milliseconds 300 }` in PowerShell while CodeDeploy switches the ALB listener; every single request returns HTTP 200 transitioning cleanly from `1.0.0` to `2.0.0`.
17. **Why does `app/server.js` bind to `"0.0.0.0"` rather than `"127.0.0.1"`?** Binding to `127.0.0.1` only accepts loopback traffic on the instance itself; the ALB connects to the EC2 instance's private VPC IP (`10.20.11.x`), requiring `0.0.0.0`.
18. **How would you detect a memory leak or slow degradation *after* traffic shifts to Green?** Add CloudWatch `TargetResponseTime` and `HTTPCode_Target_5XX_Count` alarms and trigger automated rollback alarms in CodeDeploy (`alarm_configuration`).
19. **What happens if `npm ci` runs inside CodeBuild and a dependency has a vulnerability or unavailable registry?** CodeBuild fails before packaging; caching or mirroring packages in AWS CodeArtifact mitigates external npm registry outages.
20. **How do you guarantee atomic artifact immutability?** S3 Versioning + tagging/naming releases by `<version>-<git-short-sha>` ensures two builds never silently overwrite an older rollback target.

### D. 20 Scenario-Based Troubleshooting Questions

1. **Scenario:** CodePipeline fails immediately at the `Source` stage with `Connection is not in AVAILABLE state`. **Fix:** Open AWS Console → Developer Tools → Connections → authorize the pending GitHub App connection (`Update pending connection`).
2. **Scenario:** CodeBuild fails with `npm ci` error `package-lock.json not in sync`. **Fix:** Run `npm install --package-lock-only` locally in `app/`, commit `package-lock.json`, and push.
3. **Scenario:** CodeBuild passes, but CodeDeploy fails immediately with `The overall deployment failed because too many individual instances failed deployment` / `Missing AppSpec`. **Fix:** Check `dist/` layout in `buildspec.yml`; `appspec.yml` must be at the root of `BuildArtifact`.
4. **Scenario:** CodeDeploy hangs for 60 minutes in `Pending` at `BeforeInstall`. **Fix:** EC2 instances aren't running `codedeploy-agent` or lack NAT/IAM S3 access; inspect `/var/log/user-data.log` via SSM.
5. **Scenario:** `BeforeInstall` fails with `/bin/bash^M: bad interpreter`. **Fix:** Ensure `sed -i 's/\r$//'` runs on `scripts/*.sh` in `buildspec.yml`.
6. **Scenario:** `Install` fails with `FileAlreadyExistsException: /opt/deployvision/app/server.js`. **Fix:** Add `file_exists_behavior: OVERWRITE` in `appspec.yml`.
7. **Scenario:** `AfterInstall` fails during `npm ci --omit=dev` with timeout. **Fix:** Check private subnet route table → NAT Gateway → Internet connectivity and `DeployVision-app-sg` outbound egress rule.
8. **Scenario:** `ApplicationStart` succeeds, then `ValidateService` fails after 30 seconds. **Fix:** SSH/SSM into the instance, check `/var/log/deployvision/app.log` and `systemctl status deployvision`; likely a crash on startup or missing `/etc/deployvision/app.env`.
9. **Scenario:** `ValidateService` passes locally (`127.0.0.1:3000`), but ALB Target Group marks the instance `unhealthy` (`Request timed out`). **Fix:** Check `DeployVision-app-sg` ingress allows TCP `3000` from `DeployVision-alb-sg`, and verify Express binds `"0.0.0.0"`, not `"127.0.0.1"`.
10. **Scenario:** ALB marks instance `unhealthy` with `Health checks failed with these codes: [503]`. **Fix:** `APP_HEALTH_FAIL=true` is set or app `/health` logic returned 503; inspect `/etc/deployvision/app.env` and `app.log`.
11. **Scenario:** Dashboard loads at `alb_url` but shows `CONNECTION ERROR` or `--`. **Fix:** Inspect browser DevTools Network tab for `/api/info` or `/health` errors and verify `server.js` serves `public/` static files.
12. **Scenario:** Dashboard shows `Version 2.0.0` but card color is still `BLUE`. **Fix:** Check `/var/log/deployvision/deploy.log` on the Green instance to see why `start_application.sh` fell back to `BLUE` (e.g. `infra.env` missing or EC2 missing `elasticloadbalancing:DescribeListeners` permission).
13. **Scenario:** Manual approval notification email never arrived. **Fix:** Check spam folder for the AWS SNS Subscription Confirmation link; SNS won't send notifications until confirmed.
14. **Scenario:** A human clicked **Reject** on Manual Approval, and now they want to deploy the same commit later. **Fix:** Click **Release change** in CodePipeline to start a fresh execution for the latest commit on `main`.
15. **Scenario:** `terraform apply` fails with `SubscriptionRequiredException` on CodeDeploy. **Fix:** Ensure the AWS account's billing/payment verification is complete and CodeDeploy is activated in `ap-south-1`.
16. **Scenario:** `terraform apply` fails creating `aws_lb` because two subnets are in the same AZ. **Fix:** Verify `public_a` is `ap-south-1a` and `public_b` is `ap-south-1b`.
17. **Scenario:** CodeDeploy succeeds, traffic shifts, then 10 minutes later you cannot find the old Blue instance in EC2 Console. **Fix:** Expected behavior! CodeDeploy terminated the Blue ASG after the 5-minute `termination_wait_time_in_minutes`; check CloudWatch Logs for historical logs.
18. **Scenario:** Rollback via `aws deploy create-deployment` fails with `AccessDenied` on S3. **Fix:** Verify the S3 key exists (`aws s3 ls`) and `DeployVision-ec2-role` has `s3:GetObject` on the bucket.
19. **Scenario:** `terraform destroy` fails to delete the S3 bucket. **Fix:** Expected safety feature (`force_destroy = false`); manually empty versioned objects in S3 if you truly want to delete the artifact bucket.
20. **Scenario:** AWS bill is higher than expected after leaving the lab running for 10 days. **Fix:** Two NAT Gateways cost ~$2.16/day; run `terraform destroy` when not actively demonstrating.

### E. 10 Design Decisions & Trade-Off Questions

1. **Why Blue-Green with `AllAtOnce` instead of `Canary`?** Simpler atomic traffic switch and clean UI version verification (`v1` vs `v2`) without split-session ambiguity; trade-off is 100% of users switch simultaneously after health checks pass.
2. **Why `termination_wait_time_in_minutes = 5` instead of `60` or `0`?** `0` removes any safety buffer right after cutover; `60` wastes EC2 cost for an hour; `5` minutes is ideal for verification and budget control.
3. **Why two NAT Gateways instead of one?** Matches multi-AZ high availability (no cross-AZ single point of failure); trade-off is ~$32/month extra compared to a single NAT Gateway.
4. **Why `t3.micro` with `desired_capacity = 1` instead of `2`?** Balances real ASG + Blue-Green functionality with the ~$100 budget; trade-off is single-instance steady state until scaled to `2` for full HA.
5. **Why EC2 + systemd instead of Docker/ECS?** Highlights foundational Linux, IAM, ALB, ASG, and CodeDeploy hook mechanics required by the syllabus without container orchestration complexity.
6. **Why CodeBuild runs `npm ci` + `npm test` without shipping `node_modules`?** Smaller immutable S3 artifacts and native Linux dependency compilation on target hosts; trade-off is slightly longer `AfterInstall` duration on EC2.
7. **Why use AWS CodeConnections instead of GitHub Webhooks + Personal Access Token (PAT)?** CodeConnections uses short-lived tokens and is AWS's recommended replacement for legacy GitHub OAuth v1 tokens, avoiding PAT leaks in Terraform state.
8. **Why local `terraform.tfstate` (backed up externally) instead of S3 remote backend?** Matches the solo-student project setup without bootstrapping an extra backend bucket/DynamoDB table; trade-off is no team state locking.
9. **Why `pipeline_type = "V2"` instead of `V1`?** V2 avoids the $1/month active pipeline flat fee and supports modern CodePipeline features while staying well within free tier limits for low-volume builds.
10. **Why `force_destroy = false` on the S3 artifact bucket?** Protects release artifacts and deployment history from accidental deletion during cleanup unless explicitly emptied.
