include "root" {
  path = find_in_parent_folders()
}

inputs = {
  aws_region           = "us-east-1"
  environment          = "prod"
  vpc_cidr             = "10.2.0.0/16"
  public_subnets       = ["10.2.1.0/24", "10.2.2.0/24"]
  private_subnets      = ["10.2.3.0/24", "10.2.4.0/24"]
  availability_zones   = ["us-east-1a", "us-east-1b"]
  single_nat_gateway   = false
  instance_type        = "t3.large"
  asg_min_size         = 2
  asg_max_size         = 6
  asg_desired_capacity = 3
  target_capacity      = 80
  container_cpu        = 512
  container_memory     = 1024
  desired_count        = 3
  log_retention_days   = 30
}
