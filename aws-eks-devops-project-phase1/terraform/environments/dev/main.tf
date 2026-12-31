# Phase 1 intentionally creates no workload infrastructure.
# This data source verifies that Terraform can authenticate to AWS.
# Phase 2 will add the VPC module; Phase 3 will add the EKS module.

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
