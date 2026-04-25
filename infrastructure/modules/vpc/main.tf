# VPC Module - Main Configuration with Import Resources
# Location: infrastructure/modules/vpc/main.tf
# Resources defined here will be imported (not created)

# Import existing VPC
resource "aws_vpc" "main" {
  # This resource will be imported using:
  # terraform import aws_vpc.main <vpc-id>

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-vpc"
    }
  )
}

# Import subnets
resource "aws_subnet" "all" {
  for_each = toset(data.aws_subnets.all.ids)

  vpc_id = var.vpc_id

  # These will be imported using:
  # terraform import 'aws_subnet.all[subnet-id]' subnet-id

  tags = merge(
    var.tags,
    {
      Name = "subnet-imported"
    }
  )
}

# Import security groups (except default)
resource "aws_security_group" "all" {
  for_each = toset([
    for sg in data.aws_security_groups.all.ids : sg if sg != data.aws_vpc.existing.default_security_group_id
  ])

  # These will be imported using:
  # terraform import 'aws_security_group.all[sg-id]' sg-id

  tags = merge(
    var.tags,
    {
      Name = "sg-imported"
    }
  )
}

# Import route tables (except main)
resource "aws_route_table" "all" {
  for_each = toset([
    for rt in data.aws_route_tables.all.ids : rt 
    if rt != data.aws_route_tables.all.ids[0]  # Skip main route table
  ])

  vpc_id = var.vpc_id

  # These will be imported using:
  # terraform import 'aws_route_table.all[rt-id]' rt-id

  tags = merge(
    var.tags,
    {
      Name = "rt-imported"
    }
  )
}

# Import internet gateway
resource "aws_internet_gateway" "main" {
  count = length(data.aws_internet_gateway.all.ids) > 0 ? 1 : 0

  # This will be imported using:
  # terraform import aws_internet_gateway.main <igw-id>

  tags = merge(
    var.tags,
    {
      Name = "${var.project_name}-igw"
    }
  )
}

# Import NAT gateways
resource "aws_nat_gateway" "all" {
  for_each = toset(data.aws_nat_gateways.all.ids)

  # These will be imported using:
  # terraform import 'aws_nat_gateway.all[nat-id]' nat-id

  tags = merge(
    var.tags,
    {
      Name = "nat-imported"
    }
  )
}

# Import network ACLs
resource "aws_network_acl" "all" {
  for_each = toset([
    for nacl in data.aws_network_acls.all.ids : nacl 
    if !startswith(nacl, "acl-default")  # Skip default NACL
  ])

  vpc_id = var.vpc_id

  # These will be imported using:
  # terraform import 'aws_network_acl.all[acl-id]' acl-id

  tags = merge(
    var.tags,
    {
      Name = "acl-imported"
    }
  )
}

# Optional: Import VPC Flow Logs if they exist
data "aws_flow_logs" "vpc" {
  filter {
    name   = "resource-id"
    values = [var.vpc_id]
  }
}

resource "aws_flow_log" "vpc" {
  for_each = toset(data.aws_flow_logs.vpc.ids)

  # These will be imported using:
  # terraform import 'aws_flow_log.vpc[flow-log-id]' flow-log-id

  tags = var.tags
}
