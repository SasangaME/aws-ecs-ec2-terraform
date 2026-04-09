# AWS ECS EC2 Terraform Infrastructure

Production-ready, modular Terraform infrastructure for deploying containerized applications on **AWS ECS with EC2 launch type**. Uses Terragrunt for DRY multi-environment management.

> This project is the EC2-backed counterpart to the [aws-ecs-fargate-terraform](../aws-ecs-fargate-terraform) project. Instead of serverless Fargate, containers run on EC2 instances managed by an Auto Scaling Group with ECS Capacity Providers.

---

## Architecture Overview

```
Internet Users
    |
Internet Gateway (IGW)
    |
+---------------------------------------------+
|  VPC (10.x.0.0/16)                          |
|                                              |
|  +-- Public Subnets (ALB + NAT) ----------+ |
|  |  us-east-1a          us-east-1b        | |
|  |  [ALB]               [NAT GW]          | |
|  +-----------|---------------|-----------+ |
|              |               |              |
|  +-- Private Subnets (EC2 Instances) ----+ |
|  |  us-east-1a          us-east-1b        | |
|  |                                        | |
|  |  [EC2: ECS Agent]    [EC2: ECS Agent]  | |
|  |    [Task 1]            [Task 2]        | |
|  |    [Task 3]                            | |
|  +----------------------------------------+ |
|                                              |
|  ECS Cluster: dev-ec2-cluster               |
|  Capacity Provider -> ASG (managed scaling) |
+---------------------------------------------+
    |
CloudWatch Logs (/ecs/dev/web-app)
```

---

## Key Differences from Fargate

| Feature | Fargate | EC2 (this repo) |
|---------|---------|-----------------|
| Launch type | FARGATE (serverless) | EC2 (managed instances) |
| Compute | AWS-managed | Self-managed EC2 via ASG |
| Network mode | awsvpc (ENI per task) | bridge (dynamic port mapping) |
| Target type | ip | instance |
| Scaling | Task-level only | Instance-level (ASG) + Task-level |
| Capacity provider | Fargate/Fargate Spot | ASG-backed with managed scaling |
| IAM | Execution + Task roles | Execution + Task + EC2 Instance roles |
| Cost model | Per-task (vCPU + memory/sec) | Per-instance (EC2 pricing) |
| Best for | Variable/unpredictable workloads | Steady-state, cost-sensitive, GPU |

---

## Project Structure

```
aws-ecs-ec2-terraform/
├── bootstrap/              # Remote state setup (S3 + DynamoDB)
├── infrastructure/         # Root Terraform module (orchestration)
├── live/                   # Environment-specific Terragrunt configs
│   ├── terragrunt.hcl      # Root config (remote state, backend)
│   ├── dev/
│   ├── staging/
│   └── prod/
└── modules/                # Reusable infrastructure modules
    ├── network/            # VPC, subnets, NAT, route tables
    ├── alb/                # Application Load Balancer, TLS/ACM
    ├── iam/                # Execution, task, and EC2 instance roles
    ├── asg/                # Launch template, Auto Scaling Group
    ├── ecs-cluster/        # ECS cluster with capacity provider
    └── ecs-service/        # Task definitions, services, placement
```

---

## Modules

### Network
VPC with public/private subnets across 2 AZs, Internet Gateway, NAT Gateway (single or HA), and route tables. Identical to the Fargate variant.

### ALB
Internet-facing Application Load Balancer with optional HTTPS/ACM. Security group allows ports 80 and 443 inbound.

### IAM
Three roles:
- **Execution Role**: Used by the ECS agent to pull images and write logs
- **Task Role**: Used by the application to access AWS services
- **EC2 Instance Role**: Used by container instances for ECS agent communication and SSM access. Includes an instance profile.

### ASG (New)
- **Launch Template**: Uses the latest ECS-optimized Amazon Linux 2023 AMI (fetched via SSM parameter). User data registers instances with the ECS cluster.
- **Auto Scaling Group**: Manages EC2 instances in private subnets. `protect_from_scale_in` is enabled for ECS managed termination protection.
- **Security Group**: Allows ephemeral port range (32768-65535) from ALB only.

### ECS Cluster
- ECS cluster with Container Insights enabled
- **Capacity Provider** linked to the ASG with managed scaling (target capacity configurable, default 80%)
- Managed termination protection ensures ECS drains tasks before terminating instances

### ECS Service
- **Task Definition**: Bridge network mode, EC2 compatibility, dynamic host port mapping (hostPort=0)
- **Service**: Uses capacity provider strategy instead of launch_type. Spread placement across AZs and instances.
- **Target Group**: Instance target type for dynamic port mapping
- **CloudWatch Logs**: Per-environment log groups with configurable retention

---

## Environment Configurations

| Resource | Dev | Staging | Prod |
|----------|-----|---------|------|
| VPC CIDR | 10.0.0.0/16 | 10.1.0.0/16 | 10.2.0.0/16 |
| NAT Gateways | 1 | 1 | 2 (1 per AZ) |
| Instance Type | t3.medium | t3.medium | t3.large |
| ASG Min/Max/Desired | 1/3/2 | 1/4/2 | 2/6/3 |
| ECS Tasks | 2 | 2 | 3 |
| Container CPU | 256 units | 256 units | 512 units |
| Container Memory | 512 MB | 512 MB | 1024 MB |
| Log Retention | 7 days | 14 days | 30 days |

---

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5
- [Terragrunt](https://terragrunt.gruntwork.io/docs/getting-started/install/) >= 0.50
- [AWS CLI](https://aws.amazon.com/cli/) configured with appropriate credentials
- An AWS account with permissions to create VPC, EC2, ECS, ALB, IAM, and CloudWatch resources

---

## Quick Start

### 1. Bootstrap Remote State

```bash
cd bootstrap
terraform init
terraform apply
```

This creates the S3 bucket (`ecs-ec2-terraform-state`) and DynamoDB table (`ecs-ec2-terraform-lock-table`) for remote state management.

### 2. Deploy an Environment

```bash
cd live/dev
terragrunt init
terragrunt plan
terragrunt apply
```

### 3. Access the Application

After deployment, get the ALB DNS name:

```bash
terragrunt output alb_dns_name
```

---

## Customization

### Using a Custom Container Image

Update the `container_image` input in the environment's `terragrunt.hcl`:

```hcl
inputs = {
  container_image = "123456789.dkr.ecr.us-east-1.amazonaws.com/my-app:latest"
  container_port  = 8080
}
```

### Enabling HTTPS

Set the `domain_name` input:

```hcl
inputs = {
  domain_name = "app.example.com"
}
```

Then add the DNS validation CNAME records output by `acm_domain_validation_options`.

### Changing Instance Types

```hcl
inputs = {
  instance_type = "c6i.xlarge"
}
```

---

## Security

- EC2 instances run in private subnets (no direct internet access)
- NAT Gateway provides outbound-only internet for image pulls and logs
- ALB is the sole ingress point; EC2 security group only allows ephemeral ports from ALB
- SSM agent enabled for secure instance access (no SSH/bastion needed)
- Separate IAM roles follow principle of least privilege
- Remote state encrypted with S3 SSE and locked via DynamoDB
- ECS managed termination protection prevents abrupt task interruption

---

## Cost Estimation

| Component | Dev (monthly) | Prod (monthly) |
|-----------|---------------|----------------|
| EC2 instances (2x t3.medium) | ~$60 | ~$180 (3x t3.large) |
| NAT Gateway | ~$32 | ~$65 (HA) |
| ALB | ~$18 | ~$18 |
| CloudWatch Logs | ~$5 | ~$10 |
| **Total** | **~$115** | **~$273** |

> EC2 launch type can be more cost-effective than Fargate for steady-state workloads, especially with Reserved Instances or Savings Plans.

---

## Teardown

```bash
cd live/dev
terragrunt destroy
```

To remove state infrastructure:

```bash
cd bootstrap
# Remove prevent_destroy lifecycle rule first, then:
terraform destroy
```
