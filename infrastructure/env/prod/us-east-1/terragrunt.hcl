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
  project_name        = "terragrunt-import-vpc"
  aws_region          = "us-east-1"
  
  # VPC that will be imported (change to your actual VPC ID)
  vpc_id              = "vpc-xxxxxxxxx"  # Get from: aws ec2 describe-vpcs --query 'Vpcs[0].VpcId'
}
