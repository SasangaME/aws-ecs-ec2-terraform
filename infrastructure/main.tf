terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

locals {
  cluster_name = "${var.environment}-${var.cluster_name}"
}

module "network" {
  source             = "../modules/network"
  environment        = var.environment
  vpc_cidr           = var.vpc_cidr
  public_subnets     = var.public_subnets
  private_subnets    = var.private_subnets
  availability_zones = var.availability_zones
  single_nat_gateway = var.single_nat_gateway
}

module "alb" {
  source         = "../modules/alb"
  environment    = var.environment
  vpc_id         = module.network.vpc_id
  public_subnets = module.network.public_subnets
  domain_name    = var.domain_name
}

module "iam" {
  source      = "../modules/iam"
  environment = var.environment
}

module "asg" {
  source                = "../modules/asg"
  environment           = var.environment
  vpc_id                = module.network.vpc_id
  private_subnets       = module.network.private_subnets
  alb_security_group_id = module.alb.security_group_id
  instance_profile_name = module.iam.ec2_instance_profile_name
  cluster_name          = local.cluster_name
  instance_type         = var.instance_type
  min_size              = var.asg_min_size
  max_size              = var.asg_max_size
  desired_capacity      = var.asg_desired_capacity
}

module "ecs_cluster" {
  source           = "../modules/ecs-cluster"
  cluster_name     = local.cluster_name
  asg_arn          = module.asg.asg_arn
  target_capacity  = var.target_capacity
}

module "ecs_service" {
  source                 = "../modules/ecs-service"
  environment            = var.environment
  aws_region             = var.aws_region
  cluster_id             = module.ecs_cluster.cluster_id
  vpc_id                 = module.network.vpc_id
  listener_arn           = module.alb.listener_arn
  execution_role_arn     = module.iam.execution_role_arn
  task_role_arn          = module.iam.task_role_arn
  capacity_provider_name = module.ecs_cluster.capacity_provider_name
  container_image        = var.container_image
  container_port         = var.container_port
  container_cpu          = var.container_cpu
  container_memory       = var.container_memory
  desired_count          = var.desired_count
  log_retention_days     = var.log_retention_days
  listener_rule_priority = var.listener_rule_priority
}
