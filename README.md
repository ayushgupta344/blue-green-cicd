# DeployVision — AWS Blue-Green CI/CD Platform

DeployVision is an infrastructure-as-code project that demonstrates an automated delivery workflow for a Node.js application on AWS. It combines GitHub, AWS CodePipeline, CodeBuild, CodeDeploy, Amazon S3, an Application Load Balancer (ALB), EC2 Auto Scaling Groups, and Terraform.

The pipeline validates application changes, packages a deployment artifact, pauses for manual production approval, and then deploys the release to EC2. The deployment configuration uses replacement instances and ALB traffic routing to support a Blue-Green release workflow.

## Project overview

Traditional in-place deployments update the servers that are already serving users. This can introduce downtime and make recovery from a faulty release harder. DeployVision separates build and deployment stages and uses a replacement fleet so that a release can be validated before production traffic is moved.

### Key capabilities

- **Infrastructure as Code:** Terraform modules define the AWS networking, security, compute, pipeline, deployment, artifact, and observability resources.
- **Continuous integration:** CodeBuild installs locked Node.js dependencies with `npm ci` and runs the automated test suite with `npm test`.
- **Artifact packaging:** The build produces a deployment bundle for CodeDeploy and can publish a versioned ZIP archive to Amazon S3.
- **Release governance:** CodePipeline includes a manual approval stage before production deployment.
- **Blue-Green delivery:** CodeDeploy provisions replacement EC2 instances, runs deployment lifecycle hooks, validates application health, and coordinates ALB traffic routing.
- **Application health endpoints:** The service exposes `/health`, `/ready`, and `/api/info` for health, readiness, and release metadata.
- **Operations and security:** The infrastructure includes IAM roles, security groups, private application subnets, and CloudWatch integration.

## Architecture

```mermaid
flowchart LR
    Dev[Developer] --> Git[GitHub repository]
    Git --> Conn[AWS CodeConnections]
    Conn --> Pipe[AWS CodePipeline]
    Pipe --> Build[AWS CodeBuild]
    Build --> Tests[npm ci + npm test]
    Tests --> Artifact[Build artifact]
    Artifact --> S3[Amazon S3]
    Pipe --> Approval[Manual approval]
    Approval --> Deploy[AWS CodeDeploy]
    Deploy --> Green[Replacement EC2 fleet]
    Green --> Health[Application health validation]
    Health --> ALB[Application Load Balancer]
    ALB --> Users[Users]
    TF[Terraform] -. provisions .-> Pipe
    TF -. provisions .-> S3
    TF -. provisions .-> Deploy
    TF -. provisions .-> ALB
```

### Release flow

1. A change is pushed to the configured GitHub production branch.
2. CodePipeline retrieves the source revision through AWS CodeConnections.
3. CodeBuild runs `npm ci` and `npm test`, then creates the deployment artifact.
4. The pipeline pauses at the manual approval action.
5. After approval, CodeDeploy provisions and configures replacement instances.
6. Deployment hooks start the application and validate its health.
7. CodeDeploy coordinates traffic rerouting through the ALB and completes the deployment lifecycle.

## Technology stack

| Area | Technologies |
|---|---|
| Application | Node.js 22+, Express 5 |
| Automated tests | Node.js built-in test runner (`node --test`) |
| Infrastructure as Code | Terraform, AWS provider |
| Source control | GitHub, AWS CodeConnections |
| CI/CD | AWS CodePipeline, AWS CodeBuild, AWS CodeDeploy |
| Artifact storage | Amazon S3 |
| Compute and networking | Amazon EC2, Auto Scaling Groups, VPC, ALB, subnets, NAT gateways |
| Operations | IAM, security groups, AWS Systems Manager, Amazon CloudWatch |

## Repository structure

```text
.
├── app/
│   ├── public/              # Web dashboard assets
│   ├── tests/               # Automated application tests
│   ├── package.json
│   ├── package-lock.json
│   └── server.js            # Express application and API endpoints
├── docs/
│   ├── architecture.md
│   ├── deployment-guide.md
│   ├── implementation.md
│   ├── rollback-guide.md
│   └── troubleshooting.md
├── scripts/                 # CodeDeploy lifecycle scripts
├── terraform/               # Modular AWS infrastructure
├── appspec.yml               # CodeDeploy application specification
└── buildspec.yml             # CodeBuild instructions
```

## Run locally

### Prerequisites

- Node.js 22 or later
- npm

### Install, test, and start

From the repository root:

```powershell
cd app
npm ci
npm test
npm start
```

Open [http://localhost:3000](http://localhost:3000).

### Application endpoints

| Endpoint | Purpose |
|---|---|
| `/` | Web dashboard |
| `/health` | Application health check |
| `/ready` | Readiness check |
| `/api/info` | Application version, deployment environment, and runtime metadata |

## Deploy to AWS

The AWS infrastructure is managed with Terraform. Review the configuration and the deployment guide before provisioning resources.

```powershell
cd terraform
terraform init
terraform fmt -recursive
terraform validate
terraform plan
```

Review the plan carefully before applying it:

```powershell
terraform apply
```

The deployment guide contains the environment-specific prerequisites, pipeline setup, release procedure, verification steps, and cleanup instructions: [Deployment guide](docs/deployment-guide.md).

> **Cost notice:** AWS resources such as NAT Gateways, load balancers, EC2 instances, and data transfer can incur charges while running. Review current AWS pricing for your Region and remove resources that are no longer required. Do not run `terraform destroy` until you have confirmed which resources and artifacts need to be retained.

## Rollback

The deployment group is configured for automatic rollback on deployment failure. A previous known-good release can also be redeployed, subject to the availability of its artifact and the required permissions.

See the [Rollback guide](docs/rollback-guide.md) for the recovery procedures and post-rollback verification steps.

## Documentation

- [Architecture](docs/architecture.md) — infrastructure components and request/data flows
- [Implementation walkthrough](docs/implementation.md) — application, build, and deployment implementation
- [Deployment guide](docs/deployment-guide.md) — prerequisites, provisioning, release workflow, and cleanup
- [Rollback guide](docs/rollback-guide.md) — automated and manual recovery procedures
- [Troubleshooting runbook](docs/troubleshooting.md) — common operational failures and diagnostics

## Scope and limitations

This repository is a project implementation and demonstration of AWS CI/CD and Blue-Green deployment patterns. Production adoption should additionally include environment-specific controls such as HTTPS/TLS, stronger governance and branch protection, centralized secrets management, remote and locked Terraform state, cost monitoring, and security review.

