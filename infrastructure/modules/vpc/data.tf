# VPC Module - Data Sources
# Location: infrastructure/modules/vpc/data.tf
# Use data sources to read existing resources (non-destructive)

# Get existing VPC
data "aws_vpc" "existing" {
  id = var.vpc_id
}

# Get all subnets in the VPC
data "aws_subnets" "all" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
}

# Get all security groups in the VPC
data "aws_security_groups" "all" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
}

# Get all route tables in the VPC
data "aws_route_tables" "all" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
}

# Get internet gateways
data "aws_internet_gateway" "all" {
  filter {
    name   = "attachment.vpc-id"
    values = [var.vpc_id]
  }
}

# Get NAT gateways
data "aws_nat_gateways" "all" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
}

# Get network ACLs
data "aws_network_acls" "all" {
  filter {
    name   = "association.subnet-id"
    values = flatten([for subnet in data.aws_subnets.all.ids : subnet])
  }
}
