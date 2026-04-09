variable "cluster_name" {
  description = "Name of the ECS Cluster"
  type        = string
}

variable "asg_arn" {
  description = "ARN of the Auto Scaling Group for the capacity provider"
  type        = string
}

variable "target_capacity" {
  description = "Target capacity percentage for managed scaling (1-100)"
  type        = number
  default     = 80
}
