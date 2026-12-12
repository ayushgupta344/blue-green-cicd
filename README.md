# DeployVision — Production-Style Blue-Green CI/CD Platform on AWS

## Abstract

**DeployVision** is a production-style automated Continuous Integration and Continuous Deployment (CI/CD) platform built on Amazon Web Services (AWS) using Terraform, GitHub, AWS CodeConnections, AWS CodePipeline, AWS CodeBuild, Amazon S3, AWS CodeDeploy, Application Load Balancer (ALB), and EC2 Auto Scaling Groups. It automates testing, artifact packaging, human-gated release approvals, and zero-downtime Blue-Green infrastructure deployments with automatic and manual rollback capabilities.

---

## Problem Statement

Traditional manual or in-place server deployments expose production workloads to:
- **Service Downtime:** Stopping and updating an application on the same live server interrupts active users.
- **Broken Releases Reaching Users:** Pushing untested code directly to servers causes runtime failures and outages.
- **High-Risk Rollbacks:** Reverting an in-place upgrade often leaves partial dependencies or stale processes behind.
- **Configuration Drift:** Manually provisioning cloud servers and load balancers leads to inconsistent, unreproducible environments.

---

## Objectives

1. Enforce a clean Git branching workflow (`feature/*` → `develop` → `main`) with pull requests and code reviews.
2. Automate dependency installation, unit testing (`npm test`), and versioned artifact creation in AWS CodeBuild.
3. Store immutable, encrypted, versioned deployment packages in Amazon S3.
4. Gate production releases with a mandatory Manual Approval stage in AWS CodePipeline.
5. Execute genuine AWS CodeDeploy EC2 Blue-Green deployments using Auto Scaling replacement fleets and ALB Target Group pair traffic switching.
6. Secure EC2 instances inside private subnets with IMDSv2, least-privilege IAM roles, no public SSH, and AWS Systems Manager Session Manager access.
7. Provide observability through Amazon CloudWatch Logs and Alarms, and stay within a ~$100 student project budget.

---

## Architecture Diagram

```mermaid
flowchart TB
    Dev["Developer (VS Code / PowerShell)"] -->|Push feature/* -> PR -> develop -> main| GH["GitHub Repository<br/>ayushgupta344/blue-green-cicd"]
    GH -->|AWS CodeConnections| CP["AWS CodePipeline<br/>(Source -> Build -> Approval -> Deploy)"]
    CP -->|SourceArtifact| CB["AWS CodeBuild<br/>npm ci + npm test + package"]
    CB -->|CloudWatch Logs| CW["Amazon CloudWatch<br/>Logs & Alarms"]
    CB -->|Versioned Release ZIP| S3["Amazon S3 Artifact Bucket<br/>(AES256 + Versioning + Public Block)"]
    CP -->|BuildArtifact| MA["Manual Approval Gate<br/>(Human Review + SNS Notification)"]
    MA -->|Approved| CD["AWS CodeDeploy<br/>(EC2 Blue/Green Deployment Group)"]

    subgraph VPC["Amazon VPC (10.20.0.0/16 - ap-south-1)"]
        subgraph Pub["Public Subnets (ap-south-1a, ap-south-1b)"]
            IGW["Internet Gateway"]
            NAT["2x NAT Gateways"]
            ALB["Application Load Balancer (HTTP :80)"]
        end
        subgraph Priv["Private Subnets (ap-south-1a, ap-south-1b)"]
            BTG["Blue Target Group (:3000)"]
            GTG["Green Target Group (:3000)"]
            ASG_B["BLUE EC2 Fleet (ASG)<br/>AL2023 + Node 22 + systemd"]
            ASG_G["GREEN Replacement EC2 Fleet (ASG)<br/>Provisioned by CodeDeploy"]
        end
    end

    Users["End Users / Browser"] --> IGW --> ALB
    ALB -->|Active Listener Rule| BTG --> ASG_B
    ALB -.->|Traffic Switched After /health 200| GTG -.-> ASG_G
    CD -->|Provision + Hooks + Switch Traffic| ASG_G
    CD -->|Switch Listener| ALB
    ASG_B -->|Outbound npm/S3/SSM| NAT --> IGW
    ASG_G -->|Outbound npm/S3/SSM| NAT --> IGW
    ASG_B -->|App & Deploy Logs| CW
    ASG_G -->|App & Deploy Logs| CW
```

---

## Technology Stack & AWS Services

| Layer | Technology / Service | Purpose |
|---|---|---|
| **Application** | Node.js 22 LTS, Express 5, `dotenv` | Web dashboard (`/`), `/api/info`, `/health`, `/ready` |
| **Testing** | Node.js built-in test runner (`node --test`) | Automated HTTP endpoint & health failure tests |
| **IaC** | Terraform (`>= 1.6.0`, AWS Provider `6.75.0`) | Modular, reproducible AWS infrastructure |
| **Source Control** | GitHub + AWS CodeConnections | Branch workflow and event-driven pipeline trigger |
| **CI Build** | AWS CodeBuild + `buildspec.yml` | `npm ci`, `npm test`, artifact packaging (`dist/`) |
| **Artifact Store** | Amazon S3 (AES256, Versioning, Private) | Pipeline artifacts and versioned release archives |
| **CD & Orchestration** | AWS CodePipeline + AWS CodeDeploy | 4-stage pipeline with manual approval and Blue-Green |
| **Compute & Network** | VPC, Public/Private Subnets, NAT, ALB, ASG, EC2 (AL2023) | Private compute behind public ALB |
| **Security & Ops** | IAM, Security Groups, IMDSv2, AWS SSM, CloudWatch | Least privilege, no SSH, centralized logging & alarms |

---

## Project Workflow & Branching Strategy

```
feature/<name>  ──(Pull Request)──▶  develop  ──(Pull Request)──▶  main  ──▶  AWS CodePipeline
```

- **`feature/*`:** Individual feature development or fixes (e.g., `feature/v2-release-banner`).
- **`develop`:** Integration and pre-release testing branch.
- **`main`:** Production branch monitored by AWS CodePipeline. Every merge/push to `main` triggers Source → Build → Manual Approval → Blue/Green Deploy.
- **Recommended GitHub Branch Protection (for `main` and `develop`):**
  - Require a pull request before merging.
  - Prevent force-pushes and branch deletion.
  - Require status checks / local `npm test` validation before merge.

---

## Blue-Green Deployment Explanation

1. **Initial State (BLUE):** The ALB HTTP `:80` listener forwards production traffic to `deployvision-blue-tg`, backed by the initial Auto Scaling Group running `v1.0.0` in private subnets.
2. **Replacement Fleet Provisioning (GREEN):** When a new release (`v2.0.0`) is approved in CodePipeline, CodeDeploy clones the existing Auto Scaling Group (`COPY_AUTO_SCALING_GROUP`) to launch fresh Amazon Linux 2023 instances.
3. **Lifecycle Hooks Execution:** CodeDeploy runs `ApplicationStop` → `BeforeInstall` → `Install` → `AfterInstall` (`npm ci --omit=dev` + `systemd`) → `ApplicationStart` → `ValidateService` (`/health` HTTP `200`).
4. **ALB Health Checks & Traffic Switch:** Once GREEN instances register with `deployvision-green-tg` and pass ALB `/health` checks, CodeDeploy atomically switches the ALB listener to `deployvision-green-tg`.
5. **Graceful Termination:** After a 5-minute termination wait window (`termination_wait_time_in_minutes = 5`), CodeDeploy terminates the old BLUE fleet.

---

## How to Run Locally

```powershell
cd blue-green-cicd\app
npm ci
npm test
npm start
```

Open `http://localhost:3000` in your browser, or test endpoints:
- `http://localhost:3000/api/info`
- `http://localhost:3000/health`
- `http://localhost:3000/ready`

---

## How to Deploy (Summary)

Full step-by-step instructions are in [docs/deployment-guide.md](docs/deployment-guide.md).

```powershell
cd blue-green-cicd\terraform
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

---

## Rollback Procedure (Summary)

Full instructions are in [docs/rollback-guide.md](docs/rollback-guide.md).
- **Automatic Rollback:** Configured on `DEPLOYMENT_FAILURE` (`auto_rollback_configuration`). If `ValidateService` or ALB health checks fail on the GREEN fleet, traffic never shifts and CodeDeploy rolls back automatically.
- **Manual Rollback:** Trigger a CodeDeploy re-deployment using the previous known-good S3 revision (`releases/deployvision-1.0.0-<sha>.zip`) or revert the commit on `main` and approve the pipeline.

---

## Cost Considerations (~$100 Budget)

- **Highest fixed cost:** 2× NAT Gateways in `ap-south-1` (`~$0.09/hr` / `~$2.16/day`).
- **ALB:** `~$0.0225/hr` (`~$0.54/day`) + minimal LCU usage.
- **EC2 (`t3.micro`):** `~$0.0112/hr` per instance (1 instance steady state; 2 briefly during Blue/Green swap) + 16 GB `gp3` EBS.
- **CodeBuild / CodePipeline V2 / CloudWatch:** Minimal usage falls largely within AWS Free Tier or pennies per build.
- **Important:** Run the cleanup steps in [docs/deployment-guide.md](docs/deployment-guide.md#cleanup-after-demonstration) after completing your viva and capturing screenshots.

---

## Documentation Index

- [Architecture Deep Dive](docs/architecture.md)
- [Implementation Walkthrough](docs/implementation.md)
- [Deployment & Live Demo Guide](docs/deployment-guide.md)
- [Rollback Guide](docs/rollback-guide.md)
- [Troubleshooting Runbook](docs/troubleshooting.md)
- [Viva Preparation Guide (30 Topics + 110 Questions)](docs/viva-preparation.md)

---

## Screenshots & Evidence Checklist (To Capture From AWS Console)

Capture and attach these screenshots from your live AWS Console during demonstration:

- [ ] **GitHub Repository:** `feature/*`, `develop`, and `main` branches + merged Pull Requests.
- [ ] **VPC & Subnets:** `DeployVision-vpc` (`10.20.0.0/16`), 2 public + 2 private subnets, 2 NAT Gateways.
- [ ] **S3 Artifact Bucket:** `deployvision-artifacts-...` showing versioning enabled, AES256 encryption, public access blocked, and stored release zip.
- [ ] **CodeBuild:** Successful build run (`npm test` passed) + failed build run (intentional test failure) + CloudWatch build logs.
- [ ] **CodePipeline:** 4-stage pipeline (`Source` → `Build` → `Approval` → `Deploy`) paused at Manual Approval, rejected run, and approved run.
- [ ] **ALB & Target Groups:** `deployvision-blue-tg` and `deployvision-green-tg` healthy targets + listener switching target group.
- [ ] **CodeDeploy:** Deployment details showing Blue/Green provisioning, lifecycle events (`ApplicationStop` → `ValidateService`), traffic shift, and deployment history.
- [ ] **Live Browser Output:** Dashboard showing `BLUE v1.0.0`, then `GREEN v2.0.0` (with new EC2 instance host), and finally restored `v1.0.0` after rollback.
- [ ] **CloudWatch:** Application log group (`/deployvision/development/application`), CodeBuild log group, and CloudWatch alarms.

---

## Future Enhancements

- HTTPS/TLS termination on ALB using AWS Certificate Manager (ACM) and Route 53 custom domain.
- Canary or Linear traffic shifting (e.g., `CodeDeployDefault.EC2Canary10Percent5Minutes`) for progressive delivery.
- Remote Terraform state backend using S3 + DynamoDB state locking for team collaboration.
- Containerization migration path using Amazon ECS (Fargate) with CodeDeploy Blue/Green.
