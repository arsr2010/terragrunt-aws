# Pre-Import Checklist

Complete all items before running the import process.

## Prerequisites Checklist

- [ ] **AWS CLI installed and configured**
  ```bash
  aws --version
  aws sts get-caller-identity
  ```

- [ ] **Terraform installed (>= 1.0)**
  ```bash
  terraform version
  ```

- [ ] **Terragrunt installed**
  ```bash
  terragrunt --version
  ```

- [ ] **AWS credentials have required permissions**
  - ec2:DescribeVpcs
  - ec2:DescribeSubnets
  - ec2:DescribeSecurityGroups
  - ec2:DescribeRouteTables
  - ec2:DescribeInternetGateways
  - ec2:DescribeNatGateways
  - ec2:DescribeNetworkAcls
  - s3:CreateBucket
  - s3:PutObject
  - dynamodb:CreateTable

## AWS Infrastructure Checklist

- [ ] **Identified target VPC**
  ```bash
  aws ec2 describe-vpcs --region us-east-1
  ```
  - VPC ID: `vpc-__________`
  - Region: `__________`
  - CIDR: `__________`

- [ ] **S3 bucket for remote state created**
  - Bucket name: `<account-id>-terraform-state`
  - Versioning: Enabled
  - Encryption: Enabled
  - Public access: Blocked

- [ ] **DynamoDB table for state locks created**
  - Table name: `terraform-locks`
  - Primary key: `LockID`
  - Billing mode: PAY_PER_REQUEST

## Configuration Checklist

- [ ] **Root terragrunt.hcl updated**
  - [ ] AWS region matches target region
  - [ ] S3 bucket name is correct
  - [ ] DynamoDB table name is correct

- [ ] **Environment terragrunt.hcl configured**
  - [ ] VPC ID is set correctly
  - [ ] AWS region is correct
  - [ ] Project name is set
  - [ ] Environment name is set

- [ ] **Variables configured**
  - [ ] aws_region matches
  - [ ] environment name is consistent
  - [ ] project_name is meaningful
  - [ ] tags are appropriate

## Validation Steps

### Test AWS Access
```bash
# Should show your AWS account ID
aws sts get-caller-identity

# Should show S3 bucket
aws s3 ls | grep terraform-state

# Should show DynamoDB table
aws dynamodb list-tables --query 'TableNames' --output table
```

### Test Terraform Access to VPC
```bash
# Navigate to environment directory
cd infrastructure/env/prod/us-east-1

# Test provider configuration
terragrunt init -backend=false

# Verify can see VPC
aws ec2 describe-vpcs --vpc-ids vpc-xxxxxxxxx --region us-east-1
```

### Test Terragrunt
```bash
# Should initialize without errors
terragrunt init

# Should validate without errors
terragrunt validate
```

## Import Readiness Checklist

- [ ] **Pre-flight checks passed**
  - [ ] All prerequisites installed
  - [ ] AWS credentials working
  - [ ] S3 bucket accessible
  - [ ] DynamoDB table accessible

- [ ] **Configuration validated**
  - [ ] All configuration files have correct values
  - [ ] No syntax errors in .hcl files
  - [ ] VPC ID is verified to exist in AWS

- [ ] **Resources identified**
  - [ ] Know which subnets to import
  - [ ] Know which security groups to import
  - [ ] Know which route tables to import
  - [ ] Know if IGW exists
  - [ ] Know if NAT gateways exist

- [ ] **Backup created**
  - [ ] Current AWS infrastructure documented
  - [ ] Screenshots or exports of VPC configuration
  - [ ] DNS records backed up if needed

- [ ] **Team informed**
  - [ ] Stakeholders aware of infrastructure import
  - [ ] Access to S3 bucket shared if needed
  - [ ] CI/CD pipelines configured (if applicable)

## Resources

Once all items are checked:

1. **Read** [IMPORT_GUIDE.md](./IMPORT_GUIDE.md) for detailed instructions
2. **Review** [QUICKSTART.md](./QUICKSTART.md) for quick reference
3. **Run** `scripts/import-vpc.ps1` or `scripts/import-vpc.sh`
4. **Verify** with `terragrunt show` and `terragrunt state list`

## Post-Import Checklist

- [ ] **All resources imported successfully**
  ```bash
  terragrunt state list
  ```

- [ ] **State file verified in S3**
  ```bash
  aws s3 ls s3://<account-id>-terraform-state/
  ```

- [ ] **Can generate Terraform code**
  ```bash
  terragrunt show -json | jq . > state.json
  ```

- [ ] **Versioning enabled**
  - [ ] Git tracking configured
  - [ ] .gitignore applied
  - [ ] First commit made

- [ ] **Team trained**
  - [ ] Team aware of new Terragrunt setup
  - [ ] Team knows how to run `terragrunt plan` and `terragrunt apply`
  - [ ] Team knows state is in S3

## Notes & Observations

Use this space to document any special configurations or important notes:

```
Region:             _____________
VPC ID:             _____________
Project Name:       _____________
Special Resources:  _____________
Known Issues:       _____________
Contact:            _____________
Last Updated:       _____________
```

---

**Status**: [ ] Ready to Import  |  [ ] Import in Progress  |  [ ] Import Complete

**Completed by**: _____________  |  **Date**: _____________
