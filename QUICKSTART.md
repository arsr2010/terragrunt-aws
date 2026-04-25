# Quick Start Guide for VPC Import

## 5-Minute Quick Start

### Prerequisites
- AWS CLI: `aws configure`
- Terraform: `terraform version`
- Terragrunt: `terragrunt --version`

### Step 1: Create S3 Backend (One-time)
```bash
# Get your AWS Account ID
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text

# Create S3 bucket (PowerShell)
aws s3api create-bucket `
  --bucket "$ACCOUNT_ID-terraform-state" `
  --region us-east-1

# Create DynamoDB table for locks
aws dynamodb create-table `
  --table-name terraform-locks `
  --attribute-definitions AttributeName=LockID,AttributeType=S `
  --key-schema AttributeName=LockID,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST
```

### Step 2: Find Your VPC ID
```bash
# List VPCs
aws ec2 describe-vpcs --region us-east-1 --query 'Vpcs[*].[VpcId,CidrBlock,Tags[0].Value]' --output table

# Example output:
# vpc-12345678  | 10.0.0.0/16 | my-vpc
```

### Step 3: Update Configuration
Edit `infrastructure/env/prod/us-east-1/terragrunt.hcl`:
```hcl
inputs = {
  vpc_id = "vpc-12345678"  # Your VPC ID here
  ...
}
```

### Step 4: Import VPC
```bash
# Navigate to environment directory
cd infrastructure/env/prod/us-east-1

# Initialize
terragrunt init

# Run import script (PowerShell)
&..\..\..\..\scripts\import-vpc.ps1 -VpcId "vpc-12345678"

# Or manual import
terragrunt import aws_vpc.main vpc-12345678
```

### Step 5: Verify
```bash
# View imported state
terragrunt show

# Check remote state in S3
aws s3 ls s3://$ACCOUNT_ID-terraform-state/ --recursive
```

## Common Commands

```bash
cd infrastructure/env/prod/us-east-1

# Show current state
terragrunt show

# List resources in state
terragrunt state list

# Plan changes
terragrunt plan

# Apply changes
terragrunt apply

# Destroy resources (careful!)
terragrunt destroy
```

## Directory Structure

```
infrastructure/
  terragrunt.hcl                 <- S3 backend config
  modules/vpc/                   <- VPC module (reusable)
    main.tf                      <- Resource definitions
    data.tf                      <- Read existing resources
    variables.tf                 <- Variables
    outputs.tf                   <- Outputs
    versions.tf                  <- Provider versions
  env/prod/us-east-1/           <- Environment-specific
    terragrunt.hcl               <- Environment config
    terraform.tfvars             <- Environment variables
```

## What Gets Stored Where

| Item | Location | Notes |
|------|----------|-------|
| Terraform code | Local files (.tf) | Version controlled |
| Terragrunt config | Local files (.hcl) | Version controlled |
| Terraform state | S3 bucket | Remote, encrypted, versioned |
| State locks | DynamoDB | Prevents concurrent modifications |
| Variables | terraform.tfvars | Version controlled |
| Secrets | AWS Secrets Manager | NOT in version control |

## Troubleshooting

### Error: "Error: Resource already exists in state"
```bash
# Remove from state and try again
terragrunt state rm aws_vpc.main
terragrunt import aws_vpc.main vpc-12345678
```

### Error: "Failed to put remote state"
```bash
# Check S3 bucket exists and is accessible
aws s3 ls s3://$ACCOUNT_ID-terraform-state/

# Check IAM permissions
aws iam list-attached-user-policies --user-name $USER
```

### State lock timeout
```bash
# Check DynamoDB table
aws dynamodb scan --table-name terraform-locks

# Force release (careful!)
aws dynamodb delete-item --table-name terraform-locks \
  --key '{"LockID":{"S":"path/to/lock"}}'
```

## Resources

- [Full Import Guide](./IMPORT_GUIDE.md)
- [Terragrunt Docs](https://terragrunt.gruntwork.io/)
- [Terraform Import](https://www.terraform.io/cli/import)
