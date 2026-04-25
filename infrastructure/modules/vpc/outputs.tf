# VPC Module - Outputs
# Location: infrastructure/modules/vpc/outputs.tf

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "subnets" {
  description = "Imported subnets"
  value = {
    for subnet_id, subnet in aws_subnet.all : subnet_id => {
      cidr_block            = subnet.cidr_block
      availability_zone     = subnet.availability_zone
      map_public_ip_on_launch = subnet.map_public_ip_on_launch
    }
  }
}

output "security_groups" {
  description = "Imported security groups"
  value = {
    for sg_id, sg in aws_security_group.all : sg_id => {
      name        = sg.name
      description = sg.description
    }
  }
}

output "route_tables" {
  description = "Imported route tables"
  value = {
    for rt_id, rt in aws_route_table.all : rt_id => {
      routes = rt.routes
    }
  }
}

output "internet_gateway_id" {
  description = "Internet Gateway ID (if exists)"
  value       = try(aws_internet_gateway.main[0].id, null)
}

output "nat_gateways" {
  description = "Imported NAT Gateways"
  value = {
    for nat_id, nat in aws_nat_gateway.all : nat_id => {
      public_ip = nat.public_ip
      subnet_id = nat.subnet_id
    }
  }
}

output "network_acls" {
  description = "Imported Network ACLs"
  value = {
    for acl_id, acl in aws_network_acl.all : acl_id => {
      vpc_id = acl.vpc_id
    }
  }
}
