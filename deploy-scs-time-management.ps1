# SCS Time Management CloudFormation Deployment Script (PowerShell)
# This script deploys the complete SCS Time Management system to AWS

param(
    [string]$TemplateFile = "scs-time-management-deployment.yaml",
    [string]$ParametersFile = "scs-time-management-parameters.json"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Green
Write-Host "SCS Time Management Deployment" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Generate unique deployment ID
$DeploymentId = "scs-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Write-Host "Deployment ID: $DeploymentId" -ForegroundColor Cyan
Write-Host ""

# Interactive prompts
Write-Host "Configuration:" -ForegroundColor Yellow
Write-Host ""

# Prompt for region
Write-Host "Available AWS Regions:" -ForegroundColor Cyan
Write-Host "  1. us-east-1 (N. Virginia)"
Write-Host "  2. us-east-2 (Ohio)"
Write-Host "  3. us-west-1 (N. California)"
Write-Host "  4. us-west-2 (Oregon)"
Write-Host "  5. eu-west-1 (Ireland)"
Write-Host "  6. eu-central-1 (Frankfurt)"
Write-Host "  7. ap-southeast-1 (Singapore)"
Write-Host "  8. Custom region"
Write-Host ""
$regionChoice = Read-Host "Select region (1-8) [default: 4]"

$regionMap = @{
    "1" = "us-east-1"
    "2" = "us-east-2"
    "3" = "us-west-1"
    "4" = "us-west-2"
    "5" = "eu-west-1"
    "6" = "eu-central-1"
    "7" = "ap-southeast-1"
}

if ([string]::IsNullOrWhiteSpace($regionChoice)) {
    $Region = "us-west-2"
} elseif ($regionChoice -eq "8") {
    $Region = Read-Host "Enter custom region"
} elseif ($regionMap.ContainsKey($regionChoice)) {
    $Region = $regionMap[$regionChoice]
} else {
    Write-Host "Invalid selection. Using default: us-west-2" -ForegroundColor Yellow
    $Region = "us-west-2"
}

Write-Host "Selected Region: $Region" -ForegroundColor Green
Write-Host ""

# Prompt for domain name
$DomainName = Read-Host "Enter domain name (e.g., time.staging.strategicclaims.global)"
if ([string]::IsNullOrWhiteSpace($DomainName)) {
    Write-Host "Error: Domain name is required" -ForegroundColor Red
    exit 1
}

# Prompt for stack name
$defaultStackName = "scs-time-mgmt-$(Get-Date -Format 'yyyyMMdd')"
$StackName = Read-Host "Enter stack name [default: $defaultStackName]"
if ([string]::IsNullOrWhiteSpace($StackName)) {
    $StackName = $defaultStackName
}

Write-Host ""
Write-Host "Deployment Summary:" -ForegroundColor Yellow
Write-Host "  Stack Name: $StackName" -ForegroundColor Cyan
Write-Host "  Region: $Region" -ForegroundColor Cyan
Write-Host "  Domain: $DomainName" -ForegroundColor Cyan
Write-Host "  Deployment ID: $DeploymentId" -ForegroundColor Cyan
Write-Host ""

$confirm = Read-Host "Proceed with deployment? (yes/no)"
if ($confirm -ne "yes" -and $confirm -ne "y") {
    Write-Host "Deployment cancelled" -ForegroundColor Yellow
    exit 0
}

Write-Host ""

# Check if AWS CLI is installed
try {
    aws --version | Out-Null
} catch {
    Write-Host "Error: AWS CLI is not installed" -ForegroundColor Red
    exit 1
}

# Check if template file exists
if (-not (Test-Path $TemplateFile)) {
    Write-Host "Error: Template file $TemplateFile not found" -ForegroundColor Red
    exit 1
}

# Check if parameters file exists
if (-not (Test-Path $ParametersFile)) {
    Write-Host "Error: Parameters file $ParametersFile not found" -ForegroundColor Red
    exit 1
}

Write-Host "Step 1: Validating CloudFormation template..." -ForegroundColor Yellow
try {
    aws cloudformation validate-template `
        --template-body "file://$TemplateFile" `
        --region $Region | Out-Null
    Write-Host "✓ Template validation successful" -ForegroundColor Green
} catch {
    Write-Host "✗ Template validation failed" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Step 2: Checking if stack already exists..." -ForegroundColor Yellow
$stackExists = $false
try {
    aws cloudformation describe-stacks `
        --stack-name $StackName `
        --region $Region 2>&1 | Out-Null
    $stackExists = $true
    Write-Host "Stack exists. Updating stack: $StackName" -ForegroundColor Yellow
} catch {
    Write-Host "Creating new stack: $StackName" -ForegroundColor Green
}

Write-Host ""
Write-Host "Step 3: Deploying CloudFormation stack..." -ForegroundColor Yellow
Write-Host "Stack Name: $StackName" -ForegroundColor Green
Write-Host "Region: $Region" -ForegroundColor Green
Write-Host ""

if (-not $stackExists) {
    # Create stack with dynamic parameters
    $params = Get-Content $ParametersFile | ConvertFrom-Json

    # Update DomainName parameter
    $domainParam = $params | Where-Object { $_.ParameterKey -eq "DomainName" }
    if ($domainParam) {
        $domainParam.ParameterValue = $DomainName
    }

    # Save updated parameters to temp file
    $tempParams = "$env:TEMP\scs-params-$DeploymentId.json"
    $params | ConvertTo-Json | Set-Content $tempParams

    # Create stack
    aws cloudformation create-stack `
        --stack-name $StackName `
        --template-body "file://$TemplateFile" `
        --parameters "file://$tempParams" `
        --capabilities CAPABILITY_IAM `
        --region $Region `
        --tags Key=Project,Value=SCS_Time_Management `
               Key=ManagedBy,Value=CloudFormation `
               Key=Environment,Value=Production `
               Key=DeploymentId,Value=$DeploymentId `
               Key=Domain,Value=$DomainName `
               Key=Owner,Value=$env:USERNAME

    Write-Host "✓ Stack creation initiated" -ForegroundColor Green
    Write-Host ""
    Write-Host "Waiting for stack creation to complete..." -ForegroundColor Yellow
    Write-Host "This may take 10-15 minutes..." -ForegroundColor Yellow

    aws cloudformation wait stack-create-complete `
        --stack-name $StackName `
        --region $Region

    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Stack created successfully!" -ForegroundColor Green
    } else {
        Write-Host "✗ Stack creation failed" -ForegroundColor Red
        aws cloudformation describe-stack-events `
            --stack-name $StackName `
            --region $Region `
            --max-items 10
        exit 1
    }
} else {
    # Update stack
    $updateOutput = aws cloudformation update-stack `
        --stack-name $StackName `
        --template-body "file://$TemplateFile" `
        --parameters "file://$ParametersFile" `
        --capabilities CAPABILITY_IAM `
        --region $Region 2>&1

    if ($updateOutput -match "No updates are to be performed") {
        Write-Host "No updates needed - stack is already up to date" -ForegroundColor Yellow
    } else {
        Write-Host "✓ Stack update initiated" -ForegroundColor Green
        Write-Host ""
        Write-Host "Waiting for stack update to complete..." -ForegroundColor Yellow

        aws cloudformation wait stack-update-complete `
            --stack-name $StackName `
            --region $Region

        if ($LASTEXITCODE -eq 0) {
            Write-Host "✓ Stack updated successfully!" -ForegroundColor Green
        } else {
            Write-Host "✗ Stack update failed" -ForegroundColor Red
            exit 1
        }
    }
}

Write-Host ""
Write-Host "Step 4: Retrieving stack outputs..." -ForegroundColor Yellow
$outputs = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs' `
    --output table

Write-Host $outputs

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Deployment Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Extract specific outputs
$appUrl = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs[?OutputKey==`ApplicationURL`].OutputValue' `
    --output text

$publicIp = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs[?OutputKey==`PublicIP`].OutputValue' `
    --output text

$sshCmd = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs[?OutputKey==`SSHCommand`].OutputValue' `
    --output text

Write-Host "Application URL: $appUrl" -ForegroundColor Green
Write-Host "Public IP: $publicIp" -ForegroundColor Green
Write-Host "SSH Command: $sshCmd" -ForegroundColor Green
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Upload your application code to the EC2 instance"
Write-Host "2. Update Azure AD redirect URI to: $appUrl/oauth/callback"
Write-Host "3. Access your application at: $appUrl"
Write-Host ""
Write-Host "To monitor deployment logs:" -ForegroundColor Yellow
Write-Host "ssh -i your-key.pem ec2-user@$publicIp 'tail -f /var/log/user-data.log'"
