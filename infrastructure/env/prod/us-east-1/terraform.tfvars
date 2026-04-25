# Terraform variables for production environment
# Location: infrastructure/env/prod/us-east-1/terraform.tfvars

aws_region    = "us-east-1"
environment   = "prod"
project_name  = "my-project"

# Tags applied to all resources
tags = {
  Environment = "prod"
  ManagedBy   = "Terragrunt"
  CostCenter  = "engineering"
}
