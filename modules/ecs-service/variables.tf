variable "environment" {
  description = "The deployment environment"
  type        = string
}

variable "cluster_id" {
  description = "The ID of the ECS Cluster"
  type        = string
}

variable "vpc_id" {
  description = "The ID of the VPC"
  type        = string
}

variable "execution_role_arn" {
  description = "ARN of the ECS Execution Role"
  type        = string
}

variable "task_role_arn" {
  description = "ARN of the ECS Task Role"
  type        = string
}

variable "capacity_provider_name" {
  description = "Name of the ECS capacity provider"
  type        = string
}

variable "container_name" {
  description = "Name for the container"
  type        = string
  default     = "web-app"
}

variable "container_image" {
  description = "The Docker image URI to use"
  type        = string
  default     = "public.ecr.aws/docker/library/httpd:latest"
}

variable "container_port" {
  description = "Port exposed by the container"
  type        = number
  default     = 80
}

variable "container_cpu" {
  description = "CPU units for the container (e.g., 256, 512, 1024)"
  type        = number
  default     = 256
}

variable "container_memory" {
  description = "Hard memory limit for the container in MB (e.g., 512, 1024)"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "Number of tasks to keep running"
  type        = number
  default     = 2
}

variable "listener_arn" {
  description = "The ARN of the ALB Listener"
  type        = string
}

variable "aws_region" {
  description = "AWS region used for CloudWatch log configuration"
  type        = string
}

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 7
}

variable "listener_rule_priority" {
  description = "Priority for the ALB listener rule (unique per listener)"
  type        = number
  default     = 100
}
