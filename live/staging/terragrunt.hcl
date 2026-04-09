include "root" {
  path = find_in_parent_folders()
}

inputs = {
  aws_region           = "us-east-1"
  environment          = "staging"
  vpc_cidr             = "10.1.0.0/16"
  public_subnets       = ["10.1.1.0/24", "10.1.2.0/24"]
  private_subnets      = ["10.1.3.0/24", "10.1.4.0/24"]
  availability_zones   = ["us-east-1a", "us-east-1b"]
  single_nat_gateway   = true
  instance_type        = "t3.medium"
  asg_min_size         = 1
  asg_max_size         = 4
  asg_desired_capacity = 2
  target_capacity      = 80
  container_cpu        = 256
  container_memory     = 512
  desired_count        = 2
  log_retention_days   = 14
}
