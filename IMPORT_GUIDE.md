# SETUP GUIDE: Importing Existing VPC into Terragrunt with S3 Remote State

## Overview
This guide explains how to import existing AWS VPC and related components into Terragrunt with remote state stored in S3. No new resources will be created - only existing resources will be brought under Terraform management.

## Architecture

```
infrastructure/
├── terragrunt.hcl                 # Root configuration with S3 backend
├── modules/
│   └── vpc/
│       ├── main.tf               # Import resource definitions
│       ├── variables.tf           # Variable definitions
│       ├── data.tf               # Data sources (non-destructive read)
│       └── outputs.tf            # Output values
└── env/
    └── prod/
        └── us-east-1/
            └── terragrunt.hcl    # Environment-specific configuration

scripts/
├── import-vpc.ps1                # PowerShell import script (Windows)
└── import-vpc.sh                 # Bash import script (Linux/Mac)
```

## Prerequisites

1. **AWS CLI configured** with appropriate credentials:
   ```bash
   aws configure
   aws sts get-caller-identity  # Verify access
   ```

2. **Terraform installed** (version >= 1.0):
   ```bash
   terraform version
   ```

3. **Terragrunt installed**:
   ```bash
   terragrunt version
   ```

4. **S3 bucket for remote state**:
   ```bash
   # Get your AWS Account ID
   AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
   
   # Create S3 bucket for Terraform state
   aws s3api create-bucket \
     --bucket "$AWS_ACCOUNT_ID-terraform-state" \
     --region us-east-1 \
     --acl private
   
   # Enable versioning
   aws s3api put-bucket-versioning \
     --bucket "$AWS_ACCOUNT_ID-terraform-state" \
     --versioning-configuration Status=Enabled
   
   # Enable server-side encryption
   aws s3api put-bucket-encryption \
     --bucket "$AWS_ACCOUNT_ID-terraform-state" \
     --server-side-encryption-configuration '{
       "Rules": [{
         "ApplyServerSideEncryptionByDefault": {
           "SSEAlgorithm": "AES256"
         }
       }]
     }'
   ```

5. **DynamoDB table for state locks**:
   ```bash
   aws dynamodb create-table \
     --table-name terraform-locks \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --billing-mode PAY_PER_REQUEST \
     --region us-east-1
   ```

## Step-by-Step Import Process

### Step 1: Get Your VPC ID

Get the ID of the existing VPC you want to import:

```bash
# List all VPCs
aws ec2 describe-vpcs --region us-east-1

# Or get specific VPC details
aws ec2 describe-vpcs \
  --filters "Name=cidr,Values=10.0.0.0/16" \
  --query 'Vpcs[0].VpcId' \
  --region us-east-1
```

### Step 2: Update Configuration Files

1. **Update root terragrunt.hcl** - Change region if needed:
   ```hcl
   locals {
     aws_region     = "us-east-1"  # Change to your region
   }
   ```

2. **Update environment terragrunt.hcl** - Set your VPC ID:
   ```hcl
   inputs = {
     vpc_id        = "vpc-xxxxxxxxx"  # Your actual VPC ID
     project_name  = "my-project"     # Your project name
     aws_region    = "us-east-1"      # Your region
   }
   ```

### Step 3: Initialize Terragrunt

Navigate to the environment directory and initialize:

```bash
cd infrastructure/env/prod/us-east-1
terragrunt init
```

This will:
- Download and initialize Terraform
- Create the S3 remote backend
- Generate provider.tf and backend.tf

### Step 4: Import Resources

#### Option A: Using the Import Script (Recommended)

**Windows (PowerShell):**
```powershell
cd infrastructure/env/prod/us-east-1
.\..\..\..\..\scripts\import-vpc.ps1 `
  -VpcId "vpc-xxxxxxxxx" `
  -Environment "prod" `
  -Region "us-east-1"
```

**Linux/Mac (Bash):**
```bash
cd infrastructure/env/prod/us-east-1
chmod +x ../../../../scripts/import-vpc.sh
../../../../scripts/import-vpc.sh -v vpc-xxxxxxxxx -e prod -r us-east-1
```

#### Option B: Manual Import

```bash
cd infrastructure/env/prod/us-east-1

# Import VPC
terragrunt import aws_vpc.main vpc-xxxxxxxxx

# Import subnets
terragrunt import 'aws_subnet.all["subnet-xxxxxxxxx"]' subnet-xxxxxxxxx
terragrunt import 'aws_subnet.all["subnet-yyyyyyyyy"]' subnet-yyyyyyyyy

# Import security groups
terragrunt import 'aws_security_group.all["sg-xxxxxxxxx"]' sg-xxxxxxxxx

# Import route tables
terragrunt import 'aws_route_table.all["rtb-xxxxxxxxx"]' rtb-xxxxxxxxx

# Import internet gateway
terragrunt import aws_internet_gateway.main igw-xxxxxxxxx

# Import NAT gateways
terragrunt import 'aws_nat_gateway.all["nat-xxxxxxxxx"]' nat-xxxxxxxxx
```

### Step 5: Verify the Import

Check that all resources have been imported correctly:

```bash
# Show the current state
terragrunt show

# Show specific resource
terragrunt state list
terragrunt state show aws_vpc.main
```

### Step 6: Generate Terraform Code

After importing, generate the Terraform configuration to match the state:

```bash
# Use terraform show to export current configuration
terragrunt show -json > state.json

# You can then manually create .tf files or use tools like terraformer to generate code
```

## Verifying Remote State in S3

### Check S3 bucket contents:
```bash
aws s3 ls s3://$(aws sts get-caller-identity --query Account --output text)-terraform-state/ --recursive
```

### View current state file:
```bash
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws s3 cp s3://$ACCOUNT_ID-terraform-state/env/prod/us-east-1/terraform.tfstate - | jq .
```

## Important: After Import - Create Configuration Files

The import process brings resources into the state file but you need to create corresponding Terraform code:

### Example for VPC:
```hcl
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "my-vpc"
  }
}
```

### To generate configurations programmatically, consider:
- **Terraformer** - Convert existing AWS resources to Terraform code
- **AWS CloudFormation** - Export resources as templates
- **Manual review** - Using `terraform show` output

## Workflow for Adding New Resources

After import, to add new resources:

```bash
cd infrastructure/env/prod/us-east-1

# Add resource to main.tf
# Plan changes
terragrunt plan

# Apply changes (creates new resource)
terragrunt apply
```

## State Management Commands

```bash
# List all resources in state
terragrunt state list

# Show specific resource
terragrunt state show aws_vpc.main

# Remove resource from state (without deleting AWS resource)
terragrunt state rm aws_vpc.main

# Move resource in state
terragrunt state mv aws_vpc.main aws_vpc.production

# Pull current state from S3
terragrunt state pull > current.tfstate

# Push state to S3
terragrunt state push current.tfstate
```

## Troubleshooting

### Import fails with "already exists"
- The resource already exists in the state file
- Remove it first: `terragrunt state rm aws_vpc.main`
- Then re-import

### Resource not found in AWS
- Verify the resource ID is correct
- Check the region matches
- Use AWS CLI to verify resource exists

### State lock errors
- Check DynamoDB table exists
- Ensure IAM permissions include dynamodb:PutItem, GetItem, DeleteItem

### S3 access denied
- Check IAM permissions for S3 bucket
- Verify bucket name and AWS Account ID match

## Cleanup (if needed)

To stop using Terragrunt and local state:

```bash
# Remove remote backend configuration
rm backend.tf

# Move state from S3 back to local
terragrunt state pull > terraform.tfstate
terragrunt backend local

# Verify state is local
cat terraform.tfstate
```

## Next Steps

1. **Generate full Terraform code** for all imported resources
2. **Add new resources** as needed to main.tf
3. **Create additional modules** (e.g., security groups, load balancers)
4. **Set up CI/CD pipeline** to automatically plan and apply changes
5. **Document your infrastructure** with terraform docs
6. **Set up cost monitoring** with AWS Cost Explorer

## References

- [Terragrunt Documentation](https://terragrunt.gruntwork.io/)
- [Terraform Import](https://www.terraform.io/cli/import)
- [AWS Terraform Provider](https://registry.terraform.io/providers/hashicorp/aws/latest)
- [Terraform Remote State](https://www.terraform.io/language/state/remote)
