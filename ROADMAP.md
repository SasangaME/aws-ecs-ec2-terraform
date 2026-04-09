# Roadmap

## Production Readiness Improvements

- [ ] Add ECS Service Auto Scaling (target tracking on CPU/memory)
- [ ] Add deployment circuit breaker with rollback
- [ ] Configure CloudWatch alarms for ASG and ECS metrics
- [ ] Add SNS topic for operational notifications
- [ ] Implement blue/green deployments with CodeDeploy
- [ ] Add EBS volume encryption for container instances
- [ ] Configure mixed instances policy (On-Demand + Spot) in ASG
- [ ] Add lifecycle hooks for graceful instance draining
- [ ] Enable VPC Flow Logs for network monitoring
- [ ] Add WAF integration for ALB
- [ ] Add ECR repository module for private images
- [ ] Configure ECS Exec for interactive container debugging
- [ ] Add Secrets Manager integration for environment variables
- [ ] Implement instance refresh for rolling AMI updates
- [ ] Add tagging strategy module for cost allocation
