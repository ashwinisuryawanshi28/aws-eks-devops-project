# Verify AWS account and region
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Create VPC infrastructure
module "vpc" {
  source = "../../modules/vpc"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  enable_nat_gateway   = var.enable_nat_gateway
}

# Create EKS cluster in private subnets
module "eks" {
  source = "../../modules/eks"

  cluster_name                 = "${var.project_name}-${var.environment}"
  cluster_version              = var.cluster_version
  subnet_ids                   = module.vpc.private_subnet_ids
  node_instance_types          = var.node_instance_types
  desired_size                 = var.node_desired_size
  min_size                     = var.node_min_size
  max_size                     = var.node_max_size
  disk_size                    = var.node_disk_size
  endpoint_public_access       = true
  endpoint_private_access      = true
  endpoint_public_access_cidrs = var.eks_public_access_cidrs
}
