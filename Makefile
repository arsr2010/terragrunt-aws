# Makefile for Terragrunt VPC Import
# Usage: make help

.PHONY: help init plan apply destroy show import setup

ENV ?= prod
REGION ?= us-east-1
VPC_ID ?= 
WORKING_DIR := infrastructure/env/$(ENV)/$(REGION)

help:
	@echo "Terragrunt VPC Import - Available Commands"
	@echo ""
	@echo "Setup Commands:"
	@echo "  make setup              - Setup S3 bucket and DynamoDB table"
	@echo "  make init               - Initialize Terragrunt"
	@echo ""
	@echo "Planning & Review:"
	@echo "  make show               - Show current state"
	@echo "  make plan               - Plan changes"
	@echo "  make state-list         - List resources in state"
	@echo ""
	@echo "Execution:"
	@echo "  make apply              - Apply changes"
	@echo "  make destroy            - Destroy resources"
	@echo ""
	@echo "Import:"
	@echo "  make import VPC_ID=vpc-xxx - Import VPC using import script"
	@echo "  make import-manual VPC_ID=vpc-xxx - Manual import"
	@echo ""
	@echo "Utilities:"
	@echo "  make validate           - Validate Terragrunt configuration"
	@echo "  make fmt                - Format Terraform files"
	@echo "  make clean              - Clean local Terragrunt cache"
	@echo ""
	@echo "Environment Variables:"
	@echo "  ENV=prod                 (default: prod)"
	@echo "  REGION=us-east-1         (default: us-east-1)"
	@echo "  VPC_ID=vpc-xxxxxxxxx     (required for import)"
	@echo ""
	@echo "Examples:"
	@echo "  make init ENV=prod REGION=us-east-1"
	@echo "  make plan ENV=prod REGION=us-east-1"
	@echo "  make import ENV=prod REGION=us-east-1 VPC_ID=vpc-12345678"

setup:
	@echo "Setting up S3 bucket and DynamoDB table for Terraform state..."
	@ACCOUNT_ID=$$(aws sts get-caller-identity --query Account --output text); \
	echo "AWS Account ID: $$ACCOUNT_ID"; \
	echo "Creating S3 bucket..."; \
	aws s3api create-bucket --bucket "$$ACCOUNT_ID-terraform-state" --region us-east-1 2>/dev/null || echo "Bucket already exists or error occurred"; \
	echo "Enabling S3 versioning..."; \
	aws s3api put-bucket-versioning --bucket "$$ACCOUNT_ID-terraform-state" --versioning-configuration Status=Enabled; \
	echo "Enabling S3 encryption..."; \
	aws s3api put-bucket-encryption --bucket "$$ACCOUNT_ID-terraform-state" --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}' 2>/dev/null || echo "Encryption may already be enabled"; \
	echo "Creating DynamoDB table for state locks..."; \
	aws dynamodb create-table --table-name terraform-locks --attribute-definitions AttributeName=LockID,AttributeType=S --key-schema AttributeName=LockID,KeyType=HASH --billing-mode PAY_PER_REQUEST --region us-east-1 2>/dev/null || echo "Table already exists or error occurred"; \
	echo "Setup complete!"

init:
	@echo "Initializing Terragrunt in $(WORKING_DIR)..."
	@cd $(WORKING_DIR) && terragrunt init

validate:
	@echo "Validating Terragrunt configuration..."
	@cd $(WORKING_DIR) && terragrunt validate

plan:
	@echo "Planning Terragrunt changes..."
	@cd $(WORKING_DIR) && terragrunt plan

apply:
	@echo "Applying Terragrunt changes..."
	@cd $(WORKING_DIR) && terragrunt apply

destroy:
	@echo "WARNING: This will destroy resources managed by Terraform!"
	@echo "Destroying Terragrunt resources..."
	@cd $(WORKING_DIR) && terragrunt destroy

show:
	@echo "Showing current Terragrunt state..."
	@cd $(WORKING_DIR) && terragrunt show

state-list:
	@echo "Listing resources in Terragrunt state..."
	@cd $(WORKING_DIR) && terragrunt state list

fmt:
	@echo "Formatting Terraform files..."
	@cd $(WORKING_DIR) && terragrunt fmt -recursive

clean:
	@echo "Cleaning Terragrunt cache..."
	@find . -type d -name ".terragrunt-cache" -exec rm -rf {} + 2>/dev/null || true
	@find . -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true
	@echo "Cache cleaned"

import:
	@if [ -z "$(VPC_ID)" ]; then \
		echo "Error: VPC_ID is required. Usage: make import VPC_ID=vpc-xxxxxxxxx"; \
		exit 1; \
	fi
	@echo "Importing VPC $(VPC_ID) using automated script..."
	@cd $(WORKING_DIR) && powershell -Command "& '../../../../scripts/import-vpc.ps1' -VpcId '$(VPC_ID)' -Environment '$(ENV)' -Region '$(REGION)'"

import-manual:
	@if [ -z "$(VPC_ID)" ]; then \
		echo "Error: VPC_ID is required. Usage: make import-manual VPC_ID=vpc-xxxxxxxxx"; \
		exit 1; \
	fi
	@echo "Manually importing VPC $(VPC_ID)..."
	@cd $(WORKING_DIR) && terragrunt import aws_vpc.main $(VPC_ID)

.PHONY: show plan apply destroy init help setup validate fmt clean import import-manual state-list
