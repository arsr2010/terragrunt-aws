# PowerShell script to import VPC and components into Terraform
# Usage: .\import-vpc.ps1 -VpcId "vpc-xxxxxxxxx" -Environment "prod" -Region "us-east-1"

param(
    [Parameter(Mandatory=$true)]
    [string]$VpcId,
    
    [Parameter(Mandatory=$false)]
    [string]$Environment = "prod",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",
    
    [Parameter(Mandatory=$false)]
    [string]$WorkingDir = ".\infrastructure\env\$Environment\$Region"
)

# Colors for output
function Write-Success {
    Write-Host $args -ForegroundColor Green
}

function Write-Info {
    Write-Host $args -ForegroundColor Cyan
}

function Write-Error {
    Write-Host $args -ForegroundColor Red
}

# Initialize Terragrunt
Write-Info "Initializing Terragrunt in $WorkingDir..."
Push-Location $WorkingDir

try {
    # Initialize
    terragrunt init
    
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to initialize Terragrunt"
        exit 1
    }
    
    Write-Success "Terragrunt initialized successfully"
    
    # Import VPC
    Write-Info "Importing VPC: $VpcId..."
    terragrunt import aws_vpc.main $VpcId
    
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to import VPC"
        exit 1
    }
    
    Write-Success "VPC imported successfully"
    
    # Get all subnets
    Write-Info "Fetching subnets in VPC..."
    $subnets = aws ec2 describe-subnets `
        --filters "Name=vpc-id,Values=$VpcId" `
        --query 'Subnets[*].SubnetId' `
        --output text `
        --region $Region
    
    # Import subnets
    if ($subnets) {
        Write-Info "Importing subnets..."
        foreach ($subnet in $subnets.Split()) {
            Write-Info "  Importing subnet: $subnet"
            terragrunt import "aws_subnet.all[""$subnet""]" $subnet
        }
        Write-Success "Subnets imported successfully"
    }
    
    # Get all security groups (exclude default)
    Write-Info "Fetching security groups..."
    $sgs = aws ec2 describe-security-groups `
        --filters "Name=vpc-id,Values=$VpcId" `
        --query 'SecurityGroups[?GroupName!=`default`].GroupId' `
        --output text `
        --region $Region
    
    # Import security groups
    if ($sgs) {
        Write-Info "Importing security groups..."
        foreach ($sg in $sgs.Split()) {
            Write-Info "  Importing security group: $sg"
            terragrunt import "aws_security_group.all[""$sg""]" $sg
        }
        Write-Success "Security groups imported successfully"
    }
    
    # Get all route tables (exclude main)
    Write-Info "Fetching route tables..."
    $rts = aws ec2 describe-route-tables `
        --filters "Name=vpc-id,Values=$VpcId" "Name=association.main,Values=false" `
        --query 'RouteTables[*].RouteTableId' `
        --output text `
        --region $Region
    
    # Import route tables
    if ($rts) {
        Write-Info "Importing route tables..."
        foreach ($rt in $rts.Split()) {
            Write-Info "  Importing route table: $rt"
            terragrunt import "aws_route_table.all[""$rt""]" $rt
        }
        Write-Success "Route tables imported successfully"
    }
    
    # Get internet gateway
    Write-Info "Fetching internet gateway..."
    $igw = aws ec2 describe-internet-gateways `
        --filters "Name=attachment.vpc-id,Values=$VpcId" `
        --query 'InternetGateways[0].InternetGatewayId' `
        --output text `
        --region $Region
    
    # Import internet gateway
    if ($igw -and $igw -ne "None") {
        Write-Info "Importing internet gateway: $igw"
        terragrunt import aws_internet_gateway.main $igw
        Write-Success "Internet gateway imported successfully"
    }
    
    # Get NAT gateways
    Write-Info "Fetching NAT gateways..."
    $nats = aws ec2 describe-nat-gateways `
        --filter "Name=vpc-id,Values=$VpcId" "Name=state,Values=available" `
        --query 'NatGateways[*].NatGatewayId' `
        --output text `
        --region $Region
    
    # Import NAT gateways
    if ($nats) {
        Write-Info "Importing NAT gateways..."
        foreach ($nat in $nats.Split()) {
            Write-Info "  Importing NAT gateway: $nat"
            terragrunt import "aws_nat_gateway.all[""$nat""]" $nat
        }
        Write-Success "NAT gateways imported successfully"
    }
    
    Write-Success "`nAll resources imported successfully!"
    Write-Info "`nNext steps:"
    Write-Info "1. Review the imported state: terragrunt show"
    Write-Info "2. Plan the configuration: terragrunt plan"
    Write-Info "3. Apply any adjustments: terragrunt apply"
    
}
finally {
    Pop-Location
}
