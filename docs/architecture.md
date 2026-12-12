# DeployVision Architecture

## 1. Network & Security Architecture

DeployVision uses a two-tier Multi-AZ VPC (`10.20.0.0/16`) in `ap-south-1` (`ap-south-1a` and `ap-south-1b`):

- **Public Subnets (`10.20.1.0/24`, `10.20.2.0/24`):**
  - Host the internet-facing **Application Load Balancer (`deployvision-alb`)** and two **NAT Gateways**.
  - Route `0.0.0.0/0` directly to the Internet Gateway (`igw-0103fb6c8f19bd7de`).
- **Private Subnets (`10.20.11.0/24`, `10.20.12.0/24`):**
  - Host the **EC2 Auto Scaling Group** instances (`t3.micro`, Amazon Linux 2023).
  - Have `map_public_ip_on_launch = false` — instances have **no public IP addresses** and **no public SSH (port 22)**.
  - Route outbound traffic (`0.0.0.0/0`) through the per-AZ NAT Gateways so instances can install `npm` packages, pull artifacts from S3, download the CodeDeploy agent, and connect to AWS Systems Manager (SSM).

### Security Controls

| Control | Implementation |
|---|---|
| ALB Security Group (`DeployVision-alb-sg`) | Inbound TCP `80` from `0.0.0.0/0`; outbound all |
| App Security Group (`DeployVision-app-sg`) | Inbound TCP `3000` **only from `DeployVision-alb-sg`**; no SSH port open |
| EC2 Metadata | **IMDSv2 enforced** (`http_tokens = "required"`, hop limit `1`) |
| EBS Volumes | Encrypted `gp3` (`16 GB`, `delete_on_termination = true`) |
| Instance Administration | **AWS Systems Manager Session Manager** via `AmazonSSMManagedInstanceCore` |
| S3 Artifact Bucket | Public access blocked, `BucketOwnerEnforced`, SSE-S3 `AES256`, versioning enabled |

---

## 2. CI/CD Pipeline Flow

1. **Source (`GitHub_Source`):**
   - Uses AWS CodeConnections (`CodeStarSourceConnection`) to watch the `main` branch of `ayushgupta344/blue-green-cicd`.
   - Emits `SourceArtifact` as a zip archive to S3.
2. **Build (`Build_And_Test`):**
   - AWS CodeBuild (`aws/codebuild/amazonlinux-x86_64-standard:5.0`, Node.js 22) runs `npm ci` and `npm test`.
   - Fails immediately if any unit test fails.
   - Packages `app/` (excluding `node_modules/`), `appspec.yml`, `scripts/*.sh`, and `build-metadata.env` into `dist/` (`BuildArtifact`) and uploads a versioned zip to `s3://<artifact-bucket>/releases/deployvision-<version>-<sha>.zip`.
3. **Manual Approval (`Approve_Production_Release`):**
   - Pauses the pipeline until an engineer reviews build/test status and clicks **Approve** (or **Reject** to block release).
   - Optionally notifies subscribers via Amazon SNS.
4. **Deploy (`BlueGreen_Deploy`):**
   - AWS CodeDeploy (`Server` compute platform, `BLUE_GREEN` + `WITH_TRAFFIC_CONTROL`) provisions a replacement Auto Scaling Group (`COPY_AUTO_SCALING_GROUP`).
   - Runs lifecycle scripts on replacement instances, waits for `/health` HTTP `200`, registers the new replacement fleet with the ALB target group (`deployvision-blue-tg`, while `deployvision-green-tg` is also provisioned in the LB module for standby/testing), waits for ALB target health, deregisters the old fleet, and terminates the old ASG after 5 minutes.

---

## 3. Blue-Green Target Group Switching Model

```mermaid
sequenceDiagram
    participant CP as CodePipeline
    participant CD as CodeDeploy
    participant ASG_B as Blue ASG (v1.0.0)
    participant ASG_G as Green ASG (v2.0.0)
    participant ALB as ALB Listener (:80)

    Note over ALB,ASG_B: Production traffic flows to Blue Target Group
    CP->>CD: Start Blue/Green deployment (BuildArtifact v2.0.0)
    CD->>ASG_G: Clone ASG (COPY_AUTO_SCALING_GROUP)
    ASG_G->>ASG_G: UserData + CodeDeploy Hooks (BeforeInstall -> ValidateService)
    CD->>ALB: Register Green ASG with ALB Target Group & wait for /health 200
    ALB-->>CD: Green targets healthy
    CD->>ALB: Shift traffic to Green fleet & deregister old Blue instances
    Note over ALB,ASG_G: 100% production traffic now served by Green v2.0.0
    CD->>ASG_B: Wait 5 minutes, then terminate old Blue ASG
```

---

## 4. Terraform Module Layout

| Module / File | Responsibility |
|---|---|
| `terraform/main.tf` | Existing VPC, subnets, IGW, NAT Gateways + module wiring |
| `terraform/modules/security` | ALB and App security groups |
| `terraform/modules/s3` | Encrypted, versioned artifact bucket |
| `terraform/modules/iam` | Least-privilege roles & inline policies for EC2, CodeBuild, CodeDeploy, CodePipeline |
| `terraform/modules/load-balancer` | ALB, Blue/Green target groups, HTTP `:80` listener |
| `terraform/modules/compute` | AL2023 SSM AMI lookup, IMDSv2 Launch Template, Private ASG |
| `terraform/modules/codedeploy` | CodeDeploy application & Blue/Green deployment group |
| `terraform/modules/codebuild` | CodeBuild project & CloudWatch log group |
| `terraform/modules/codepipeline` | 4-stage CodePipeline (`Source` → `Build` → `Approval` → `Deploy`) |
| `terraform/modules/observability` | App CloudWatch log group, SNS topic, ALB health & 5xx alarms |
