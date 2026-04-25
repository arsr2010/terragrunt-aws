# Terragrunt AWS VPC Import Guide

A complete Terragrunt setup for importing existing AWS VPC and core components into Terraform state, with remote state management in S3 and DynamoDB locking.

## 🎯 What This Does

This repository provides:
- **Infrastructure as Code** (IaC) structure using Terragrunt
- **Import existing resources** without creating new ones
- **Remote state management** in S3 with encryption and versioning
- **State locking** with DynamoDB to prevent concurrent modifications
- **Automated import scripts** for easy resource import
- **Multi-environment support** (dev/staging/prod)

## 📋 Key Features

✅ **No New Resources Created** - Only imports existing AWS infrastructure  
✅ **Remote State in S3** - Centralized, encrypted, versioned state  
✅ **State Locking** - DynamoDB prevents concurrent modifications  
✅ **Automated Scripts** - PowerShell and Bash import scripts  
✅ **Module Structure** - Reusable Terraform modules  
✅ **Data Sources** - Non-destructive reading of existing resources  
✅ **Comprehensive Documentation** - Guides and checklists  

## 🚀 Quick Start

### 1. Prerequisites
```bash
aws --version
terraform version
terragrunt --version
aws sts get-caller-identity
```

### 2. Setup S3 & DynamoDB (One-time)
```bash
# Get account ID
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text

# Create S3 bucket
aws s3api create-bucket --bucket "$ACCOUNT_ID-terraform-state" --region us-east-1

# Create DynamoDB table
aws dynamodb create-table --table-name terraform-locks \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

### 3. Find Your VPC
```bash
aws ec2 describe-vpcs --region us-east-1 --query 'Vpcs[*].[VpcId,CidrBlock]' --output table
```

### 4. Configure
Edit `infrastructure/env/prod/us-east-1/terragrunt.hcl`:
```hcl
inputs = {
  vpc_id = "vpc-xxxxxxxxx"  # Your VPC ID
}
```

### 5. Import
```bash
cd infrastructure/env/prod/us-east-1
terragrunt init
&..\..\..\..\scripts\import-vpc.ps1 -VpcId "vpc-xxxxxxxxx"
```

**See [QUICKSTART.md](./QUICKSTART.md) for complete 5-minute setup**

## 📁 Directory Structure

```
infrastructure/
  terragrunt.hcl (S3 backend, provider)
  modules/vpc/
    main.tf (import resources)
    variables.tf
    outputs.tf
    data.tf (read existing)
  env/prod/us-east-1/
    terragrunt.hcl (environment config)
    terraform.tfvars (variables)

scripts/
  import-vpc.ps1 (PowerShell)
  import-vpc.sh (Bash)
```

## 📚 Documentation

- **[QUICKSTART.md](./QUICKSTART.md)** - 5-minute quick start guide
- **[IMPORT_GUIDE.md](./IMPORT_GUIDE.md)** - Complete step-by-step guide
- **[CHECKLIST.md](./CHECKLIST.md)** - Pre-import validation checklist

## 🔐 Remote State & Locking

- **State Storage**: AWS S3 (encrypted, versioned)
- **State Locking**: DynamoDB (prevents concurrent modifications)
- **Access**: IAM-controlled, never public
- **Backup**: S3 versioning maintains history

## 🛠️ Common Commands

```bash
cd infrastructure/env/prod/us-east-1

terragrunt init              # Initialize
terragrunt show             # View state
terragrunt state list       # List resources
terragrunt plan             # Plan changes
terragrunt apply            # Apply changes
terragrunt destroy          # Destroy resources
```

## ⚠️ Important Notes

- **No new resources created** - Only imports existing AWS infrastructure
- **Verify VPC ID** before importing
- **Notify team** about infrastructure import
- **Backup configuration** before starting
- **State is remote** - Never edit locally

## 🔗 Resources

- [Terragrunt Documentation](https://terragrunt.gruntwork.io/)
- [Terraform Import](https://www.terraform.io/cli/import)
- [AWS Terraform Provider](https://registry.terraform.io/providers/hashicorp/aws/latest)

---

**Start with**: [QUICKSTART.md](./QUICKSTART.md) → [IMPORT_GUIDE.md](./IMPORT_GUIDE.md)
