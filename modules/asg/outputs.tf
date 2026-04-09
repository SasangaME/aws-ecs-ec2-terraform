output "asg_arn" {
  value       = aws_autoscaling_group.ecs.arn
  description = "ARN of the Auto Scaling Group"
}

output "asg_name" {
  value       = aws_autoscaling_group.ecs.name
  description = "Name of the Auto Scaling Group"
}

output "instance_security_group_id" {
  value       = aws_security_group.ecs_instances.id
  description = "Security group ID for ECS EC2 instances"
}
