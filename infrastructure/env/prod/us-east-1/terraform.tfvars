# Terraform variables for production environment
# Location: infrastructure/env/prod/us-east-1/terraform.tfvars

aws_region    = "us-east-1"
environment   = "prod"
project_name  = "terragrunt-import-vpc"

# Tags applied to all resources
tags = {
  # Project & Management
  Project       = "terragrunt-import-vpc"
  Environment   = "prod"
  ManagedBy     = "Terragrunt"
  
  # Resource Information
  ResourceType  = "VPC-Infrastructure"
  Component     = "Network"
  
  # Infrastructure Details
  Region        = "us-east-1"
  Cloud         = "AWS"
  CloudProvider = "Amazon Web Services"
  
  # Billing & Cost Management
  CostCenter    = "engineering"
  CostTracking  = "enabled"
  BillingCode   = "aws-vpc-import"
  
  # Compute & Infrastructure
  Compute       = "VPC-Networking"
  InfraType     = "Network-Infrastructure"
  
  # Additional Tags
  CreatedBy     = "Terraform"
  Purpose       = "VPC Import and Management"
}
