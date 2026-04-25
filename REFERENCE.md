# Quick Reference Card

Quick lookup for commands, configurations, and common tasks.

## 🎯 Essential Commands

### Setup (One-time)
```bash
# Create S3 bucket
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
aws s3api create-bucket --bucket "$ACCOUNT_ID-terraform-state" --region us-east-1

# Create DynamoDB table
aws dynamodb create-table --table-name terraform-locks `
  --attribute-definitions AttributeName=LockID,AttributeType=S `
  --key-schema AttributeName=LockID,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST
```

### Initialize
```bash
cd infrastructure/env/prod/us-east-1
terragrunt init
```

### Import
```bash
# Using script (recommended)
&../../../../scripts/import-vpc.ps1 -VpcId "vpc-xxxxxxxxx"

# Or manually
terragrunt import aws_vpc.main vpc-xxxxxxxxx
```

### Planning & Apply
```bash
# Show what will happen
terragrunt plan

# Make changes
terragrunt apply

# Remove from state (without deleting AWS resource)
terragrunt state rm aws_vpc.main

# View current state
terragrunt show
```

---

## 📁 Key Files to Edit

### Root Configuration
**File**: `infrastructure/terragrunt.hcl`
```hcl
locals {
  aws_region     = "us-east-1"      # ← Change your region
}

remote_state {
  config = {
    bucket = "${local.aws_account_id}-terraform-state"  # ← Auto-filled
    region = "us-east-1"                                 # ← Change your region
  }
}
```

### Environment Config
**File**: `infrastructure/env/prod/us-east-1/terragrunt.hcl`
```hcl
inputs = {
  vpc_id        = "vpc-xxxxxxxxx"   # ← Your VPC ID
  project_name  = "my-project"      # ← Your project
  aws_region    = "us-east-1"       # ← Your region
  environment   = "prod"             # ← prod/staging/dev
}
```

### Environment Variables
**File**: `infrastructure/env/prod/us-east-1/terraform.tfvars`
```hcl
aws_region    = "us-east-1"
environment   = "prod"
project_name  = "my-project"
tags = {
  Environment = "prod"
  ManagedBy   = "Terragrunt"
}
```

---

## 🔍 Find Your Resources

### Get VPC ID
```bash
# List all VPCs
aws ec2 describe-vpcs --region us-east-1 --query 'Vpcs[*].[VpcId,CidrBlock,Tags]' --output table

# Get specific VPC
aws ec2 describe-vpcs --filters "Name=tag:Name,Values=my-vpc" --query 'Vpcs[0].VpcId' --output text
```

### Get VPC Components
```bash
# Subnets
aws ec2 describe-subnets --filters "Name=vpc-id,Values=vpc-xxx" --query 'Subnets[*].[SubnetId,CidrBlock]' --output table

# Security Groups
aws ec2 describe-security-groups --filters "Name=vpc-id,Values=vpc-xxx" --query 'SecurityGroups[*].[GroupId,GroupName]' --output table

# Route Tables
aws ec2 describe-route-tables --filters "Name=vpc-id,Values=vpc-xxx" --query 'RouteTables[*].[RouteTableId,Tags]' --output table

# Internet Gateway
aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=vpc-xxx" --query 'InternetGateways[*].InternetGatewayId' --output text

# NAT Gateways
aws ec2 describe-nat-gateways --filter "Name=vpc-id,Values=vpc-xxx" --query 'NatGateways[*].[NatGatewayId,State]' --output table
```

---

## 📊 Check State

```bash
# List resources
terragrunt state list

# Show specific resource
terragrunt state show aws_vpc.main

# Show as JSON
terragrunt show -json | jq .

# Show specific resource as JSON
terragrunt state show -json aws_vpc.main | jq .

# Check S3 remotely
aws s3 ls s3://$ACCOUNT_ID-terraform-state/ --recursive

# Download state
aws s3 cp s3://$ACCOUNT_ID-terraform-state/env/prod/us-east-1/terraform.tfstate . 
```

---

## 🛠️ Terraform Import Syntax

### Single Resource
```bash
terragrunt import aws_vpc.main vpc-xxxxxxxxx
```

### Multiple Resources (for_each)
```bash
terragrunt import 'aws_subnet.all["subnet-xxx"]' subnet-xxx
terragrunt import 'aws_subnet.all["subnet-yyy"]' subnet-yyy

terragrunt import 'aws_security_group.all["sg-xxx"]' sg-xxx
terragrunt import 'aws_security_group.all["sg-yyy"]' sg-yyy
```

### With Maps/Index
```bash
terragrunt import 'aws_route_table.all["rtb-xxx"]' rtb-xxx
```

---

## ⚠️ Common Issues & Fixes

### Resource Already Exists
```bash
# Solution: Remove from state and re-import
terragrunt state rm aws_vpc.main
terragrunt import aws_vpc.main vpc-xxxxxxxxx
```

### S3 Bucket Not Found
```bash
# Verify bucket
aws s3 ls | grep terraform-state

# Check account ID
aws sts get-caller-identity --query Account --output text
```

### DynamoDB Lock Stuck
```bash
# View locks
aws dynamodb scan --table-name terraform-locks

# Remove lock (dangerous!)
aws dynamodb delete-item --table-name terraform-locks \
  --key '{"LockID":{"S":"env/prod/us-east-1/terraform.tfstate"}}'
```

### Import Fails with Permission Error
```bash
# Check AWS credentials
aws sts get-caller-identity

# Check IAM policy includes:
# - ec2:Describe*
# - s3:GetObject, PutObject
# - dynamodb:GetItem, PutItem
```

---

## 📝 Directory Structure Quick View

```
infrastructure/
  terragrunt.hcl ........................ S3 backend config
  modules/
    vpc/
      main.tf .......................... Import resources
      variables.tf ..................... Input variables
      data.tf .......................... Read existing resources
      outputs.tf ....................... Export values
  env/
    prod/
      us-east-1/
        terragrunt.hcl ................. Environment config
        terraform.tfvars ............... Variables

scripts/
  import-vpc.ps1 ........................ PowerShell import
  import-vpc.sh ......................... Bash import

Documentation/
  README.md ............................ Project overview
  QUICKSTART.md ........................ 5-min setup
  IMPORT_GUIDE.md ...................... Detailed guide
  CHECKLIST.md ......................... Pre-import checklist
  EXAMPLES.md .......................... Advanced usage
```

---

## 🔐 Security Best Practices

```bash
# 1. Enable S3 versioning
aws s3api put-bucket-versioning --bucket $BUCKET --versioning-configuration Status=Enabled

# 2. Enable S3 encryption
aws s3api put-bucket-encryption --bucket $BUCKET --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

# 3. Block public access
aws s3api put-public-access-block --bucket $BUCKET --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

# 4. Enable MFA delete (requires root account)
aws s3api put-bucket-versioning --bucket $BUCKET --versioning-configuration Status=Enabled,MFADelete=Enabled --mfa "SERIAL 123456"
```

---

## 📋 Makefile Shortcuts

```bash
make help                          # Show all commands
make setup                         # Setup S3 & DynamoDB
make init                          # Initialize
make plan                          # Show changes
make apply                         # Apply changes
make destroy                       # Destroy resources
make show                          # Show state
make import VPC_ID=vpc-xxx         # Import VPC
make state-list                    # List resources
make validate                      # Validate config
```

---

## 🚀 Step-by-Step Quick Start

### Step 1: Setup (5 min)
```bash
aws configure
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
aws s3api create-bucket --bucket "$ACCOUNT_ID-terraform-state" --region us-east-1
aws dynamodb create-table --table-name terraform-locks --attribute-definitions AttributeName=LockID,AttributeType=S --key-schema AttributeName=LockID,KeyType=HASH --billing-mode PAY_PER_REQUEST
```

### Step 2: Configure (3 min)
```bash
# Edit infrastructure/env/prod/us-east-1/terragrunt.hcl
# Set vpc_id = "vpc-xxxxxxxxx"
# Set project_name = "your-project"
```

### Step 3: Initialize (2 min)
```bash
cd infrastructure/env/prod/us-east-1
terragrunt init
```

### Step 4: Import (5 min)
```bash
&../../../../scripts/import-vpc.ps1 -VpcId "vpc-xxxxxxxxx"
```

### Step 5: Verify (2 min)
```bash
terragrunt show
terragrunt state list
```

**Total Time: ~17 minutes**

---

## 🎓 Learning Resources

| Topic | Resource |
|-------|----------|
| Terragrunt | https://terragrunt.gruntwork.io/ |
| Terraform Import | https://www.terraform.io/cli/import |
| AWS Provider | https://registry.terraform.io/providers/hashicorp/aws/latest |
| State Management | https://www.terraform.io/language/state |

---

## 📞 Support

| Issue | Solution |
|-------|----------|
| Setup help | See `QUICKSTART.md` |
| Import help | See `IMPORT_GUIDE.md` |
| Validation | See `CHECKLIST.md` |
| Advanced | See `EXAMPLES.md` |
| Structure | See `PROJECT_STRUCTURE.md` |

---

**Last Updated**: 2024  
**Quick Reference v1.0**
