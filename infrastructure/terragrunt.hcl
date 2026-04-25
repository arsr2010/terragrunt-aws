# Root terragrunt configuration
# This file contains common settings inherited by all modules

terraform {
  extra_arguments "common_vars" {
    commands = ["plan", "apply", "destroy", "validate"]
    arguments = [
      "-var-file=${get_terragrunt_dir()}/terraform.tfvars"
    ]
  }
}

# Configure S3 backend for remote state
remote_state {
  backend = "s3"
  config = {
    encrypt        = true
    bucket         = "${local.aws_account_id}-terraform-state"
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"

    skip_credentials_validation = false
    skip_requesting_account_id  = false
  }

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

# Generate AWS provider configuration
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
terraform {
  required_version = ">= 1.0"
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
      Project     = var.project_name
      ManagedBy   = "Terragrunt"
      ImportedAt  = timestamp()
    }
  }
}
EOF
}

# Local variables
locals {
  aws_account_id = run_cmd("--terragrunt-quiet", "aws", "sts", "get-caller-identity", "--query", "Account", "--output", "text")
  aws_region     = "us-east-1"  # Change to your region
}
