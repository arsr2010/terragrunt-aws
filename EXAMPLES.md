# Examples: Extending the Terragrunt Setup

This document shows how to add additional modules beyond the VPC to your Terragrunt infrastructure.

## Adding More Modules

The structure supports multiple modules. Here's how to add them:

### Example 1: Adding Security Groups Module

Create directory structure:
```
infrastructure/
└── modules/
    ├── vpc/
    └── security-groups/
        ├── main.tf
        ├── variables.tf
        ├── outputs.tf
        └── versions.tf
```

Update `infrastructure/env/prod/us-east-1/terragrunt.hcl`:
```hcl
include "root" {
  path = find_in_parent_folders()
}

# VPC import
terraform {
  source = "${get_parent_terragrunt_dir()}/modules/vpc"
}

# OR for multiple modules, use this pattern:
# terraform {
#   source = local.terraform_source
# }
```

### Example 2: Multi-Module Setup

For managing multiple resource types, create a more complex structure:

```
infrastructure/
├── modules/
│   ├── vpc/
│   ├── security-groups/
│   ├── load-balancers/
│   ├── rds/
│   └── lambda/
└── env/
    └── prod/
        ├── us-east-1/
        │   └── terragrunt.hcl
        └── eu-west-1/
            └── terragrunt.hcl
```

## Adding Network Resources

### Import RDS Database

Create `infrastructure/modules/rds/main.tf`:
```hcl
# Data source to read existing RDS instance
data "aws_db_instance" "existing" {
  db_instance_identifier = var.db_instance_id
}

# Resource to import
resource "aws_db_instance" "main" {
  # Will be populated by import
  identifier = var.db_instance_id
}

# Get parameter group
data "aws_db_parameter_group" "existing" {
  name = data.aws_db_instance.existing.parameter_group_name
}

resource "aws_db_parameter_group" "main" {
  # Will be populated by import
  name = data.aws_db_instance.existing.parameter_group_name
}
```

### Import Load Balancer

Create `infrastructure/modules/alb/main.tf`:
```hcl
# Data source
data "aws_lb" "existing" {
  arn = var.load_balancer_arn
}

# Resource to import
resource "aws_lb" "main" {
  arn = var.load_balancer_arn
}

# Target groups
data "aws_lb_target_group" "existing" {
  arn = var.target_group_arn
}

resource "aws_lb_target_group" "main" {
  arn = var.target_group_arn
}

# Listeners
data "aws_lb_listener" "existing" {
  load_balancer_arn = data.aws_lb.existing.arn
  port              = 443
}

resource "aws_lb_listener" "main" {
  load_balancer_arn = aws_lb.main.arn
  port              = 443
}
```

## Organizing Environments

### Multi-Region Setup

```
infrastructure/
└── env/
    └── prod/
        ├── us-east-1/
        │   └── terragrunt.hcl
        ├── us-west-2/
        │   └── terragrunt.hcl
        └── eu-west-1/
            └── terragrunt.hcl
```

Use:
```bash
cd infrastructure/env/prod/us-east-1
terragrunt plan

cd infrastructure/env/prod/us-west-2
terragrunt plan
```

### Multi-Environment Setup

```
infrastructure/
└── env/
    ├── dev/
    │   └── us-east-1/
    ├── staging/
    │   └── us-east-1/
    └── prod/
        ├── us-east-1/
        └── eu-west-1/
```

Use:
```bash
cd infrastructure/env/dev/us-east-1
terragrunt init
terragrunt plan
```

## Shared Configuration

### Create Environment-Specific Variables

Create `infrastructure/env/prod/region.tfvars`:
```hcl
aws_region = "us-east-1"
```

Create `infrastructure/env/prod/us-east-1/environment.tfvars`:
```hcl
environment = "prod"
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
```

Update `terragrunt.hcl`:
```hcl
terraform {
  extra_arguments "prod_vars" {
    commands = ["plan", "apply"]
    arguments = [
      "-var-file=${get_terragrunt_dir()}/../region.tfvars",
      "-var-file=${get_terragrunt_dir()}/environment.tfvars",
    ]
  }
}
```

## Remote Dependencies

### Reference Outputs from Other Modules

In VPC module `outputs.tf`:
```hcl
output "vpc_id" {
  value = aws_vpc.main.id
}

output "subnets" {
  value = aws_subnet.all
}
```

In RDS module `variables.tf`:
```hcl
variable "vpc_id" {
  description = "VPC ID from VPC module"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs from VPC module"
  type        = list(string)
}
```

In RDS `terragrunt.hcl`:
```hcl
dependency "vpc" {
  config_path = "../vpc"
}

inputs = {
  vpc_id = dependency.vpc.outputs.vpc_id
  subnet_ids = dependency.vpc.outputs.subnet_ids
}
```

## Advanced: Conditional Imports

Use Terragrunt variables to conditionally import resources:

```hcl
# terragrunt.hcl
locals {
  import_rds          = contains(var.resources_to_import, "rds")
  import_load_balancer = contains(var.resources_to_import, "alb")
}

inputs = merge(
  local.import_rds ? { rds_instance_id = var.rds_instance_id } : {},
  local.import_load_balancer ? { alb_arn = var.alb_arn } : {},
)
```

Run:
```bash
terragrunt apply -var 'resources_to_import=["rds","alb"]'
```

## Testing Imports

Before importing to production, test in a dev environment:

```bash
# Test in dev
cd infrastructure/env/dev/us-east-1
terragrunt init
terragrunt import aws_vpc.main vpc-test123

# Verify before prod
terragrunt show

# Then do prod
cd infrastructure/env/prod/us-east-1
terragrunt import aws_vpc.main vpc-prod456
```

## Scaling Across Teams

### Team-Based Organization

```
infrastructure/
└── teams/
    ├── platform/
    │   └── modules/
    │       ├── vpc/
    │       └── network/
    └── application/
        └── modules/
            ├── compute/
            └── storage/
```

Each team manages their own modules.

### Shared Backend

All teams use the same S3 bucket and DynamoDB table:

```hcl
remote_state {
  backend = "s3"
  config = {
    bucket = "${local.aws_account_id}-terraform-state"
    key    = "${path_relative_to_include()}/terraform.tfstate"
  }
}
```

State files are organized by path automatically.

## Using Terragrunt Functions

### Run AWS CLI Commands

```hcl
locals {
  vpc_id = run_cmd("--terragrunt-quiet", "aws", "ec2", "describe-vpcs",
    "--query", "Vpcs[0].VpcId", "--output", "text")
}
```

### Read External Files

```hcl
locals {
  tags = read_terraformvars("tags.tfvars").tags
}
```

### Get AWS Account Info

```hcl
locals {
  aws_account_id = run_cmd("--terragrunt-quiet", "aws", "sts",
    "get-caller-identity", "--query", "Account", "--output", "text")
  region = "us-east-1"
}
```

## State Migration

### Moving Resources Between States

```bash
# Source: Get resource from one state
cd infrastructure/env/prod/us-east-1
terragrunt state show aws_vpc.main > vpc-state.txt

# Target: Move to another state
cd infrastructure/env/staging/us-east-1
terragrunt state push ../vpc-state.txt
```

## Monitoring & Logging

### Enable Detailed Logging

```bash
cd infrastructure/env/prod/us-east-1

# Debug logging
terragrunt --terragrunt-log-level DEBUG plan

# Terraform debug
TF_LOG=DEBUG terragrunt plan

# Trace logging
TF_LOG=TRACE terragrunt plan
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Terragrunt Plan

on: [pull_request]

jobs:
  plan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: hashicorp/setup-terraform@v2
      
      - name: Install Terragrunt
        run: |
          wget https://github.com/gruntwork-io/terragrunt/releases/download/v0.40.0/terragrunt_linux_amd64
          chmod +x terragrunt_linux_amd64
          sudo mv terragrunt_linux_amd64 /usr/local/bin/terragrunt
      
      - name: Terragrunt Plan
        run: |
          cd infrastructure/env/prod/us-east-1
          terragrunt plan
        env:
          AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
          AWS_SECRET_ACCESS_KEY: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
```

---

These examples show how to extend your Terragrunt setup for more complex infrastructure management.
