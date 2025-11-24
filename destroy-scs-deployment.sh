#!/bin/bash

# SCS Time Management - Cleanup/Destroy Script (Bash)
# This script safely destroys a CloudFormation deployment and all associated resources

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Parse command line arguments
STACK_NAME=""
REGION=""
DEPLOYMENT_ID=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -s|--stack)
            STACK_NAME="$2"
            shift 2
            ;;
        -r|--region)
            REGION="$2"
            shift 2
            ;;
        -d|--deployment-id)
            DEPLOYMENT_ID="$2"
            shift 2
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            exit 1
            ;;
    esac
done

echo -e "${RED}========================================${NC}"
echo -e "${RED}SCS Time Management - Destroy Deployment${NC}"
echo -e "${RED}========================================${NC}"
echo ""

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI is not installed${NC}"
    exit 1
fi

# If no parameters provided, list available stacks
if [ -z "$STACK_NAME" ] && [ -z "$DEPLOYMENT_ID" ]; then
    echo -e "${YELLOW}Available SCS Time Management Stacks:${NC}"
    echo ""

    # List all regions if no region specified
    if [ -z "$REGION" ]; then
        REGIONS=("us-east-1" "us-east-2" "us-west-1" "us-west-2" "eu-west-1" "eu-central-1")
    else
        REGIONS=("$REGION")
    fi

    for reg in "${REGIONS[@]}"; do
        stacks=$(aws cloudformation list-stacks \
            --region $reg \
            --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE \
            --query "StackSummaries[?contains(StackName, 'scs-time')].[StackName, StackStatus, CreationTime]" \
            --output text 2>/dev/null || true)

        if [ -n "$stacks" ]; then
            echo -e "${CYAN}Region: $reg${NC}"
            echo "$stacks" | while read -r stack_name status created; do
                # Get tags
                tags=$(aws cloudformation describe-stacks \
                    --stack-name "$stack_name" \
                    --region $reg \
                    --query 'Stacks[0].Tags' \
                    --output json 2>/dev/null || echo "[]")

                deploy_id=$(echo "$tags" | jq -r '.[] | select(.Key=="DeploymentId") | .Value // "N/A"')
                domain=$(echo "$tags" | jq -r '.[] | select(.Key=="Domain") | .Value // "N/A"')

                echo "  Stack: $stack_name"
                echo "    Status: $status"
                echo "    Created: $created"
                echo "    DeploymentId: $deploy_id"
                echo "    Domain: $domain"
                echo ""
            done
        fi
    done

    echo ""
    echo -e "${CYAN}Usage:${NC}"
    echo "  $0 -s <stack-name> -r <region>"
    echo "  OR"
    echo "  $0 -d <deployment-id> -r <region>"
    echo ""
    exit 0
fi

# Determine region if not provided
if [ -z "$REGION" ]; then
    echo -e "${CYAN}Available AWS Regions:${NC}"
    echo "  1. us-east-1 (N. Virginia)"
    echo "  2. us-east-2 (Ohio)"
    echo "  3. us-west-1 (N. California)"
    echo "  4. us-west-2 (Oregon)"
    echo "  5. eu-west-1 (Ireland)"
    echo "  6. eu-central-1 (Frankfurt)"
    echo ""
    read -p "Select region (1-6) [default: 4]: " region_choice

    case "$region_choice" in
        1) REGION="us-east-1" ;;
        2) REGION="us-east-2" ;;
        3) REGION="us-west-1" ;;
        4) REGION="us-west-2" ;;
        5) REGION="eu-west-1" ;;
        6) REGION="eu-central-1" ;;
        "") REGION="us-west-2" ;;
        *) echo -e "${YELLOW}Invalid selection. Using default: us-west-2${NC}"; REGION="us-west-2" ;;
    esac
fi

# Find stack by DeploymentId if provided
if [ -n "$DEPLOYMENT_ID" ]; then
    echo -e "${YELLOW}Searching for deployment with ID: $DEPLOYMENT_ID${NC}"

    all_stacks=$(aws cloudformation list-stacks \
        --region $REGION \
        --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE \
        --query "StackSummaries[].StackName" \
        --output json)

    for stack_name in $(echo "$all_stacks" | jq -r '.[]'); do
        tags=$(aws cloudformation describe-stacks \
            --stack-name "$stack_name" \
            --region $REGION \
            --query 'Stacks[0].Tags' \
            --output json 2>/dev/null || echo "[]")

        deploy_tag=$(echo "$tags" | jq -r '.[] | select(.Key=="DeploymentId") | .Value // ""')
        if [ "$deploy_tag" = "$DEPLOYMENT_ID" ]; then
            STACK_NAME="$stack_name"
            break
        fi
    done

    if [ -z "$STACK_NAME" ]; then
        echo -e "${RED}Error: No stack found with DeploymentId: $DEPLOYMENT_ID${NC}"
        exit 1
    fi

    echo -e "${GREEN}Found stack: $STACK_NAME${NC}"
fi

# Verify stack exists
if ! aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION &> /dev/null; then
    echo -e "${RED}Error: Stack '$STACK_NAME' not found in region $REGION${NC}"
    exit 1
fi

# Get stack details
tags=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Tags' \
    --output json)

deploy_id=$(echo "$tags" | jq -r '.[] | select(.Key=="DeploymentId") | .Value // "N/A"')
domain=$(echo "$tags" | jq -r '.[] | select(.Key=="Domain") | .Value // "N/A"')

echo ""
echo -e "${YELLOW}Stack Details:${NC}"
echo -e "  Stack Name: ${CYAN}$STACK_NAME${NC}"
echo -e "  Region: ${CYAN}$REGION${NC}"
echo -e "  Deployment ID: ${CYAN}$deploy_id${NC}"
echo -e "  Domain: ${CYAN}$domain${NC}"
echo ""

# Get resources that will be deleted
echo -e "${YELLOW}Resources that will be deleted:${NC}"
aws cloudformation describe-stack-resources \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'StackResources[].{Type:ResourceType, ID:PhysicalResourceId}' \
    --output table

echo ""
echo -e "${RED}WARNING: This will permanently delete all resources including:${NC}"
echo -e "  ${YELLOW}- EC2 Instance and Elastic IP${NC}"
echo -e "  ${YELLOW}- All application data and databases${NC}"
echo -e "  ${YELLOW}- Security groups and IAM roles${NC}"
echo -e "  ${YELLOW}- Route53 DNS record${NC}"
echo ""

read -p "Type the stack name to confirm deletion [$STACK_NAME]: " confirm1
if [ "$confirm1" != "$STACK_NAME" ]; then
    echo -e "${YELLOW}Stack name does not match. Deletion cancelled.${NC}"
    exit 0
fi

read -p "Are you absolutely sure? This cannot be undone! (yes/no): " confirm2
if [ "$confirm2" != "yes" ] && [ "$confirm2" != "YES" ]; then
    echo -e "${YELLOW}Deletion cancelled${NC}"
    exit 0
fi

echo ""
echo -e "${YELLOW}Deleting stack: $STACK_NAME${NC}"

# Delete the stack
aws cloudformation delete-stack \
    --stack-name $STACK_NAME \
    --region $REGION

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Stack deletion initiated${NC}"
    echo ""
    echo -e "${YELLOW}Waiting for stack deletion to complete...${NC}"
    echo -e "${YELLOW}This may take several minutes...${NC}"

    aws cloudformation wait stack-delete-complete \
        --stack-name $STACK_NAME \
        --region $REGION

    if [ $? -eq 0 ]; then
        echo ""
        echo -e "${GREEN}========================================${NC}"
        echo -e "${GREEN}✓ Stack deleted successfully!${NC}"
        echo -e "${GREEN}========================================${NC}"
        echo ""
        echo -e "${GREEN}Stack '$STACK_NAME' and all associated resources have been deleted.${NC}"
        echo ""

        # Check for orphaned resources
        echo -e "${YELLOW}Note: Please verify the following in AWS Console:${NC}"
        echo -e "  ${CYAN}- Route53 DNS record has been removed${NC}"
        echo -e "  ${CYAN}- No orphaned volumes or snapshots${NC}"
        echo -e "  ${CYAN}- Elastic IP has been released${NC}"
    else
        echo ""
        echo -e "${RED}✗ Stack deletion failed or timed out${NC}"
        echo ""
        echo -e "${YELLOW}Check stack events for details:${NC}"
        aws cloudformation describe-stack-events \
            --stack-name $STACK_NAME \
            --region $REGION \
            --max-items 20
    fi
else
    echo -e "${RED}✗ Failed to initiate stack deletion${NC}"
    exit 1
fi
