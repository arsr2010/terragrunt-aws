#!/bin/bash
# Bash script to import VPC and components into Terraform
# Usage: ./import-vpc.sh -v vpc-xxxxxxxxx -e prod -r us-east-1

set -e

VPC_ID=""
ENVIRONMENT="prod"
REGION="us-east-1"
WORKING_DIR=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--vpc-id)
            VPC_ID="$2"
            shift 2
            ;;
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -r|--region)
            REGION="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Validate VPC ID
if [ -z "$VPC_ID" ]; then
    echo "Error: VPC ID is required"
    echo "Usage: $0 -v vpc-xxxxxxxxx [-e environment] [-r region]"
    exit 1
fi

WORKING_DIR="./infrastructure/env/$ENVIRONMENT/$REGION"

# Color functions
success() {
    echo -e "\033[0;32m$*\033[0m"
}

info() {
    echo -e "\033[0;36m$*\033[0m"
}

error() {
    echo -e "\033[0;31m$*\033[0m"
}

# Initialize Terragrunt
info "Initializing Terragrunt in $WORKING_DIR..."
cd "$WORKING_DIR"

terragrunt init || { error "Failed to initialize Terragrunt"; exit 1; }
success "Terragrunt initialized successfully"

# Import VPC
info "Importing VPC: $VPC_ID..."
terragrunt import aws_vpc.main "$VPC_ID"
success "VPC imported successfully"

# Get and import subnets
info "Fetching subnets in VPC..."
SUBNETS=$(aws ec2 describe-subnets \
    --filters "Name=vpc-id,Values=$VPC_ID" \
    --query 'Subnets[*].SubnetId' \
    --output text \
    --region "$REGION")

if [ -n "$SUBNETS" ]; then
    info "Importing subnets..."
    for subnet in $SUBNETS; do
        info "  Importing subnet: $subnet"
        terragrunt import "aws_subnet.all[\"$subnet\"]" "$subnet"
    done
    success "Subnets imported successfully"
fi

# Get and import security groups
info "Fetching security groups..."
SG_IDS=$(aws ec2 describe-security-groups \
    --filters "Name=vpc-id,Values=$VPC_ID" \
    --query 'SecurityGroups[?GroupName!=`default`].GroupId' \
    --output text \
    --region "$REGION")

if [ -n "$SG_IDS" ]; then
    info "Importing security groups..."
    for sg in $SG_IDS; do
        info "  Importing security group: $sg"
        terragrunt import "aws_security_group.all[\"$sg\"]" "$sg"
    done
    success "Security groups imported successfully"
fi

# Get and import route tables
info "Fetching route tables..."
ROUTE_TABLE_IDS=$(aws ec2 describe-route-tables \
    --filters "Name=vpc-id,Values=$VPC_ID" "Name=association.main,Values=false" \
    --query 'RouteTables[*].RouteTableId' \
    --output text \
    --region "$REGION")

if [ -n "$ROUTE_TABLE_IDS" ]; then
    info "Importing route tables..."
    for rt in $ROUTE_TABLE_IDS; do
        info "  Importing route table: $rt"
        terragrunt import "aws_route_table.all[\"$rt\"]" "$rt"
    done
    success "Route tables imported successfully"
fi

# Get and import internet gateway
info "Fetching internet gateway..."
IGW=$(aws ec2 describe-internet-gateways \
    --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
    --query 'InternetGateways[0].InternetGatewayId' \
    --output text \
    --region "$REGION")

if [ -n "$IGW" ] && [ "$IGW" != "None" ]; then
    info "Importing internet gateway: $IGW"
    terragrunt import aws_internet_gateway.main "$IGW"
    success "Internet gateway imported successfully"
fi

# Get and import NAT gateways
info "Fetching NAT gateways..."
NAT_GW=$(aws ec2 describe-nat-gateways \
    --filter "Name=vpc-id,Values=$VPC_ID" "Name=state,Values=available" \
    --query 'NatGateways[*].NatGatewayId' \
    --output text \
    --region "$REGION")

if [ -n "$NAT_GW" ]; then
    info "Importing NAT gateways..."
    for nat in $NAT_GW; do
        info "  Importing NAT gateway: $nat"
        terragrunt import "aws_nat_gateway.all[\"$nat\"]" "$nat"
    done
    success "NAT gateways imported successfully"
fi

success "\nAll resources imported successfully!"
info "\nNext steps:"
info "1. Review the imported state: terragrunt show"
info "2. Plan the configuration: terragrunt plan"
info "3. Apply any adjustments: terragrunt apply"
