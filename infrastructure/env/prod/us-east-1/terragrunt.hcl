# Terragrunt configuration for VPC import
# Location: infrastructure/env/prod/us-east-1/terragrunt.hcl

include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "${get_parent_terragrunt_dir()}/modules/vpc"
}

inputs = {
  environment         = "prod"
  project_name        = "my-project"  # Change to your project
  aws_region          = "us-east-1"   # Change to your region
  
  # VPC that will be imported (change to your actual VPC ID)
  vpc_id              = "vpc-xxxxxxxxx"  # Get from: aws ec2 describe-vpcs --query 'Vpcs[0].VpcId'
  
  # Optional: import subnets, security groups, etc.
  # You can get these with AWS CLI or AWS Console
}
