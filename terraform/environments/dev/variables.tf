variable "aws_region" {
  description = "AWS region for the development environment."
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project identifier used for resource tags and names."
  type        = string
  default     = "aws-eks-devops"
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"
}
