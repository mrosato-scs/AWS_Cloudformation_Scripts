# SCS Time Management - Cleanup/Destroy Script (PowerShell)
# This script safely destroys a CloudFormation deployment and all associated resources

param(
    [string]$StackName,
    [string]$Region,
    [string]$DeploymentId
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Red
Write-Host "SCS Time Management - Destroy Deployment" -ForegroundColor Red
Write-Host "========================================" -ForegroundColor Red
Write-Host ""

# Check if AWS CLI is installed
try {
    aws --version | Out-Null
} catch {
    Write-Host "Error: AWS CLI is not installed" -ForegroundColor Red
    exit 1
}

# If no parameters provided, list available stacks
if ([string]::IsNullOrWhiteSpace($StackName) -and [string]::IsNullOrWhiteSpace($DeploymentId)) {
    Write-Host "Available SCS Time Management Stacks:" -ForegroundColor Yellow
    Write-Host ""

    # List all regions if no region specified
    if ([string]::IsNullOrWhiteSpace($Region)) {
        $regions = @("us-east-1", "us-east-2", "us-west-1", "us-west-2", "eu-west-1", "eu-central-1")
    } else {
        $regions = @($Region)
    }

    $stacks = @()
    foreach ($reg in $regions) {
        try {
            $regionStacks = aws cloudformation list-stacks `
                --region $reg `
                --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE `
                --query "StackSummaries[?contains(StackName, 'scs-time')].{Name:StackName, Status:StackStatus, Created:CreationTime}" `
                --output json 2>$null | ConvertFrom-Json

            foreach ($stack in $regionStacks) {
                # Get tags
                $tags = aws cloudformation describe-stacks `
                    --stack-name $stack.Name `
                    --region $reg `
                    --query 'Stacks[0].Tags' `
                    --output json 2>$null | ConvertFrom-Json

                $deployId = ($tags | Where-Object { $_.Key -eq "DeploymentId" }).Value
                $domain = ($tags | Where-Object { $_.Key -eq "Domain" }).Value

                $stacks += [PSCustomObject]@{
                    StackName = $stack.Name
                    Region = $reg
                    Status = $stack.Status
                    Created = $stack.Created
                    DeploymentId = $deployId
                    Domain = $domain
                }
            }
        } catch {
            # Skip region if no access or no stacks
        }
    }

    if ($stacks.Count -eq 0) {
        Write-Host "No SCS Time Management stacks found" -ForegroundColor Yellow
        exit 0
    }

    # Display stacks
    $stacks | Format-Table -AutoSize

    Write-Host ""
    Write-Host "Usage:" -ForegroundColor Cyan
    Write-Host "  .\destroy-scs-deployment.ps1 -StackName <name> -Region <region>"
    Write-Host "  OR"
    Write-Host "  .\destroy-scs-deployment.ps1 -DeploymentId <id> -Region <region>"
    Write-Host ""
    exit 0
}

# Determine region
if ([string]::IsNullOrWhiteSpace($Region)) {
    Write-Host "Available AWS Regions:" -ForegroundColor Cyan
    Write-Host "  1. us-east-1 (N. Virginia)"
    Write-Host "  2. us-east-2 (Ohio)"
    Write-Host "  3. us-west-1 (N. California)"
    Write-Host "  4. us-west-2 (Oregon)"
    Write-Host "  5. eu-west-1 (Ireland)"
    Write-Host "  6. eu-central-1 (Frankfurt)"
    Write-Host ""
    $regionChoice = Read-Host "Select region (1-6) [default: 4]"

    $regionMap = @{
        "1" = "us-east-1"
        "2" = "us-east-2"
        "3" = "us-west-1"
        "4" = "us-west-2"
        "5" = "eu-west-1"
        "6" = "eu-central-1"
    }

    if ([string]::IsNullOrWhiteSpace($regionChoice)) {
        $Region = "us-west-2"
    } elseif ($regionMap.ContainsKey($regionChoice)) {
        $Region = $regionMap[$regionChoice]
    } else {
        Write-Host "Invalid selection. Using default: us-west-2" -ForegroundColor Yellow
        $Region = "us-west-2"
    }
}

# Find stack by DeploymentId if provided
if (-not [string]::IsNullOrWhiteSpace($DeploymentId)) {
    Write-Host "Searching for deployment with ID: $DeploymentId" -ForegroundColor Yellow

    try {
        $allStacks = aws cloudformation list-stacks `
            --region $Region `
            --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE `
            --query "StackSummaries[].StackName" `
            --output json | ConvertFrom-Json

        foreach ($stackName in $allStacks) {
            $tags = aws cloudformation describe-stacks `
                --stack-name $stackName `
                --region $Region `
                --query 'Stacks[0].Tags' `
                --output json 2>$null | ConvertFrom-Json

            $deployTag = ($tags | Where-Object { $_.Key -eq "DeploymentId" }).Value
            if ($deployTag -eq $DeploymentId) {
                $StackName = $stackName
                break
            }
        }

        if ([string]::IsNullOrWhiteSpace($StackName)) {
            Write-Host "Error: No stack found with DeploymentId: $DeploymentId" -ForegroundColor Red
            exit 1
        }

        Write-Host "Found stack: $StackName" -ForegroundColor Green
    } catch {
        Write-Host "Error searching for deployment: $_" -ForegroundColor Red
        exit 1
    }
}

# Verify stack exists
try {
    $stackInfo = aws cloudformation describe-stacks `
        --stack-name $StackName `
        --region $Region `
        --output json 2>&1 | ConvertFrom-Json

    if ($LASTEXITCODE -ne 0) {
        Write-Host "Error: Stack '$StackName' not found in region $Region" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "Error: Stack '$StackName' not found in region $Region" -ForegroundColor Red
    exit 1
}

# Get stack details
$tags = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Tags' `
    --output json | ConvertFrom-Json

$deployId = ($tags | Where-Object { $_.Key -eq "DeploymentId" }).Value
$domain = ($tags | Where-Object { $_.Key -eq "Domain" }).Value

Write-Host ""
Write-Host "Stack Details:" -ForegroundColor Yellow
Write-Host "  Stack Name: $StackName" -ForegroundColor Cyan
Write-Host "  Region: $Region" -ForegroundColor Cyan
Write-Host "  Deployment ID: $deployId" -ForegroundColor Cyan
Write-Host "  Domain: $domain" -ForegroundColor Cyan
Write-Host ""

# Get resources that will be deleted
$resources = aws cloudformation describe-stack-resources `
    --stack-name $StackName `
    --region $Region `
    --query 'StackResources[].{Type:ResourceType, ID:PhysicalResourceId}' `
    --output table

Write-Host "Resources that will be deleted:" -ForegroundColor Yellow
Write-Host $resources
Write-Host ""

Write-Host "WARNING: This will permanently delete all resources including:" -ForegroundColor Red
Write-Host "  - EC2 Instance and Elastic IP" -ForegroundColor Yellow
Write-Host "  - All application data and databases" -ForegroundColor Yellow
Write-Host "  - Security groups and IAM roles" -ForegroundColor Yellow
Write-Host "  - Route53 DNS record" -ForegroundColor Yellow
Write-Host ""

$confirm1 = Read-Host "Type the stack name to confirm deletion [$StackName]"
if ($confirm1 -ne $StackName) {
    Write-Host "Stack name does not match. Deletion cancelled." -ForegroundColor Yellow
    exit 0
}

$confirm2 = Read-Host "Are you absolutely sure? This cannot be undone! (yes/no)"
if ($confirm2 -ne "yes" -and $confirm2 -ne "YES") {
    Write-Host "Deletion cancelled" -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "Deleting stack: $StackName" -ForegroundColor Yellow

# Delete the stack
aws cloudformation delete-stack `
    --stack-name $StackName `
    --region $Region

if ($LASTEXITCODE -eq 0) {
    Write-Host "✓ Stack deletion initiated" -ForegroundColor Green
    Write-Host ""
    Write-Host "Waiting for stack deletion to complete..." -ForegroundColor Yellow
    Write-Host "This may take several minutes..." -ForegroundColor Yellow

    aws cloudformation wait stack-delete-complete `
        --stack-name $StackName `
        --region $Region

    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host "✓ Stack deleted successfully!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""
        Write-Host "Stack '$StackName' and all associated resources have been deleted." -ForegroundColor Green
        Write-Host ""

        # Check for orphaned resources
        Write-Host "Note: Please verify the following in AWS Console:" -ForegroundColor Yellow
        Write-Host "  - Route53 DNS record has been removed" -ForegroundColor Cyan
        Write-Host "  - No orphaned volumes or snapshots" -ForegroundColor Cyan
        Write-Host "  - Elastic IP has been released" -ForegroundColor Cyan
    } else {
        Write-Host ""
        Write-Host "✗ Stack deletion failed or timed out" -ForegroundColor Red
        Write-Host ""
        Write-Host "Check stack events for details:" -ForegroundColor Yellow
        aws cloudformation describe-stack-events `
            --stack-name $StackName `
            --region $Region `
            --max-items 20
    }
} else {
    Write-Host "✗ Failed to initiate stack deletion" -ForegroundColor Red
    exit 1
}
