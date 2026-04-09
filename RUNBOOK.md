# Runbook

Operational procedures for the AWS ECS EC2 infrastructure.

---

## Table of Contents

1. [Deployment](#deployment)
2. [Scaling](#scaling)
3. [Troubleshooting](#troubleshooting)
4. [Instance Management](#instance-management)
5. [Container Debugging](#container-debugging)
6. [Rollback](#rollback)
7. [Disaster Recovery](#disaster-recovery)

---

## Deployment

### Deploy a New Version

1. Push your new container image to ECR
2. Update the `container_image` variable with the new tag
3. Run Terragrunt:

```bash
cd live/<environment>
terragrunt plan
terragrunt apply
```

ECS will perform a rolling update, draining old tasks and launching new ones.

### Force a New Deployment (Same Image Tag)

```bash
aws ecs update-service \
  --cluster <env>-ec2-cluster \
  --service <env>-service \
  --force-new-deployment
```

---

## Scaling

### Scale ECS Tasks

Update `desired_count` in the environment's Terragrunt config and apply, or use the CLI:

```bash
aws ecs update-service \
  --cluster <env>-ec2-cluster \
  --service <env>-service \
  --desired-count 5
```

The capacity provider will automatically scale the ASG if more EC2 capacity is needed.

### Scale EC2 Instances Manually

```bash
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name <env>-ecs-asg \
  --desired-capacity 4
```

> Note: ECS managed scaling handles this automatically. Manual scaling should be temporary.

### Check ASG Status

```bash
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names <env>-ecs-asg \
  --query "AutoScalingGroups[0].{Min:MinSize,Max:MaxSize,Desired:DesiredCapacity,Instances:Instances[*].{Id:InstanceId,State:LifecycleState}}"
```

---

## Troubleshooting

### ECS Tasks Not Starting

1. Check service events:

```bash
aws ecs describe-services \
  --cluster <env>-ec2-cluster \
  --services <env>-service \
  --query "services[0].events[:10]"
```

2. Check stopped task reasons:

```bash
aws ecs list-tasks --cluster <env>-ec2-cluster --desired-status STOPPED
aws ecs describe-tasks --cluster <env>-ec2-cluster --tasks <task-arn> \
  --query "tasks[0].{StopCode:stopCode,Reason:stoppedReason,Container:containers[0].reason}"
```

3. Check container instance capacity:

```bash
aws ecs list-container-instances --cluster <env>-ec2-cluster
aws ecs describe-container-instances \
  --cluster <env>-ec2-cluster \
  --container-instances <instance-arn> \
  --query "containerInstances[0].{Status:status,CPU:remainingResources[?name=='CPU'].integerValue,Memory:remainingResources[?name=='MEMORY'].integerValue,RunningTasks:runningTasksCount}"
```

### Container Instance Not Joining Cluster

1. Check the instance's user data is correctly setting `ECS_CLUSTER`
2. Verify the instance profile has `AmazonEC2ContainerServiceforEC2Role`
3. Connect via SSM and check the ECS agent:

```bash
aws ssm start-session --target <instance-id>
# Then on the instance:
sudo systemctl status ecs
sudo cat /etc/ecs/ecs.config
sudo journalctl -u ecs -n 50
```

### Health Check Failures

1. Check target group health:

```bash
aws elbv2 describe-target-health \
  --target-group-arn <target-group-arn>
```

2. Verify the container is responding on its port:

```bash
# Connect to instance via SSM, then:
docker ps
curl http://localhost:<dynamic-host-port>/
```

### High Memory/CPU on Instances

```bash
aws ecs describe-container-instances \
  --cluster <env>-ec2-cluster \
  --container-instances $(aws ecs list-container-instances --cluster <env>-ec2-cluster --query "containerInstanceArns" --output text) \
  --query "containerInstances[*].{Id:ec2InstanceId,CPU_Remaining:remainingResources[?name=='CPU'].integerValue|[0],Memory_Remaining:remainingResources[?name=='MEMORY'].integerValue|[0],Tasks:runningTasksCount}"
```

---

## Instance Management

### View Container Instances

```bash
aws ecs list-container-instances --cluster <env>-ec2-cluster --status ACTIVE
```

### Drain a Container Instance

Draining prevents new tasks from being placed and gracefully moves existing tasks:

```bash
aws ecs update-container-instances-state \
  --cluster <env>-ec2-cluster \
  --container-instances <container-instance-arn> \
  --status DRAINING
```

### Connect to Instance via SSM

```bash
aws ssm start-session --target <instance-id>
```

### Update AMI (Rolling Instance Refresh)

After updating the launch template AMI:

```bash
aws autoscaling start-instance-refresh \
  --auto-scaling-group-name <env>-ecs-asg \
  --preferences '{"MinHealthyPercentage": 50}'
```

---

## Container Debugging

### View Application Logs

```bash
aws logs tail /ecs/<env>/web-app --follow
```

### View Specific Task Logs

```bash
aws logs get-log-events \
  --log-group-name /ecs/<env>/web-app \
  --log-stream-name ecs/<container-name>/<task-id>
```

### List Running Containers on an Instance

```bash
# Via SSM session:
docker ps
docker logs <container-id>
docker stats
```

---

## Rollback

### Rollback to Previous Task Definition

```bash
# List task definition revisions
aws ecs list-task-definitions --family-prefix <env>-task --sort DESC

# Update service to use previous revision
aws ecs update-service \
  --cluster <env>-ec2-cluster \
  --service <env>-service \
  --task-definition <env>-task:<previous-revision>
```

### Rollback Infrastructure

```bash
cd live/<environment>

# Check git log for previous state
git log --oneline

# Revert to previous commit and apply
git checkout <commit-hash> -- .
terragrunt plan
terragrunt apply
```

---

## Disaster Recovery

### Recreate an Environment

```bash
cd live/<environment>
terragrunt destroy  # if partially broken
terragrunt apply    # fresh deployment
```

### Restore Terraform State

State is versioned in S3. To restore a previous version:

```bash
aws s3api list-object-versions \
  --bucket ecs-ec2-terraform-state \
  --prefix ecs-ec2/<env>/terraform.tfstate

aws s3api get-object \
  --bucket ecs-ec2-terraform-state \
  --key ecs-ec2/<env>/terraform.tfstate \
  --version-id <version-id> \
  terraform.tfstate.backup
```

### Emergency: Replace All Instances

If instances are unhealthy and tasks cannot run:

```bash
# Terminate all instances — ASG will replace them
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name <env>-ecs-asg \
  --desired-capacity 0

# Wait for termination, then scale back up
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name <env>-ecs-asg \
  --desired-capacity <original-count>
```
