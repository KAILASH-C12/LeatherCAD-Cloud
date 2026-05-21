# ==============================================
# Terraform Main Configuration
# ==============================================
# This is the root module that ties everything together.
# 
# Usage:
#   cd infra/terraform
#   terraform init
#   terraform plan -out=plan.tfplan
#   terraform apply plan.tfplan
# ==============================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Remote state (uncomment after creating S3 bucket)
  # backend "s3" {
  #   bucket = "leathercad-terraform-state"
  #   key    = "eks/terraform.tfstate"
  #   region = "ap-south-1"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "LeatherCAD"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}
