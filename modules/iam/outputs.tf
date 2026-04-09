output "execution_role_arn" {
  value       = aws_iam_role.ecs_execution_role.arn
  description = "Execution role ARN for ECS tasks"
}

output "task_role_arn" {
  value       = aws_iam_role.ecs_task_role.arn
  description = "Task role ARN for ECS service"
}

output "execution_role_name" {
  value = aws_iam_role.ecs_execution_role.name
}

output "task_role_name" {
  value = aws_iam_role.ecs_task_role.name
}

output "ec2_instance_profile_name" {
  value       = aws_iam_instance_profile.ecs_ec2.name
  description = "Instance profile name for ECS EC2 container instances"
}

output "ec2_instance_profile_arn" {
  value       = aws_iam_instance_profile.ecs_ec2.arn
  description = "Instance profile ARN for ECS EC2 container instances"
}

output "ec2_instance_role_name" {
  value = aws_iam_role.ec2_instance_role.name
}
