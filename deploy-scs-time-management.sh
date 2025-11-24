#!/bin/bash

# SCS Time Management CloudFormation Deployment Script
# This script deploys the complete SCS Time Management system to AWS

set -e

# Configuration
STACK_NAME="scs-time-management-prod"
TEMPLATE_FILE="scs-time-management-deployment.yaml"
PARAMETERS_FILE="scs-time-management-parameters.json"
REGION="us-west-2"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}SCS Time Management Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI is not installed${NC}"
    exit 1
fi

# Check if template file exists
if [ ! -f "$TEMPLATE_FILE" ]; then
    echo -e "${RED}Error: Template file $TEMPLATE_FILE not found${NC}"
    exit 1
fi

# Check if parameters file exists
if [ ! -f "$PARAMETERS_FILE" ]; then
    echo -e "${RED}Error: Parameters file $PARAMETERS_FILE not found${NC}"
    exit 1
fi

echo -e "${YELLOW}Step 1: Validating CloudFormation template...${NC}"
aws cloudformation validate-template \
    --template-body file://$TEMPLATE_FILE \
    --region $REGION > /dev/null

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Template validation successful${NC}"
else
    echo -e "${RED}✗ Template validation failed${NC}"
    exit 1
fi

echo ""
echo -e "${YELLOW}Step 2: Checking if stack already exists...${NC}"
STACK_EXISTS=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION 2>&1 || true)

if echo "$STACK_EXISTS" | grep -q "does not exist"; then
    echo -e "${GREEN}Creating new stack: $STACK_NAME${NC}"
    OPERATION="create-stack"
else
    echo -e "${YELLOW}Stack exists. Updating stack: $STACK_NAME${NC}"
    OPERATION="update-stack"
fi

echo ""
echo -e "${YELLOW}Step 3: Deploying CloudFormation stack...${NC}"
echo -e "Stack Name: ${GREEN}$STACK_NAME${NC}"
echo -e "Region: ${GREEN}$REGION${NC}"
echo ""

if [ "$OPERATION" = "create-stack" ]; then
    aws cloudformation create-stack \
        --stack-name $STACK_NAME \
        --template-body file://$TEMPLATE_FILE \
        --parameters file://$PARAMETERS_FILE \
        --capabilities CAPABILITY_IAM \
        --region $REGION \
        --tags Key=Project,Value=SCS_Time_Management \
               Key=ManagedBy,Value=CloudFormation \
               Key=Environment,Value=Production

    echo -e "${GREEN}✓ Stack creation initiated${NC}"
    echo ""
    echo -e "${YELLOW}Waiting for stack creation to complete...${NC}"
    echo -e "${YELLOW}This may take 10-15 minutes...${NC}"

    aws cloudformation wait stack-create-complete \
        --stack-name $STACK_NAME \
        --region $REGION

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Stack created successfully!${NC}"
    else
        echo -e "${RED}✗ Stack creation failed${NC}"
        aws cloudformation describe-stack-events \
            --stack-name $STACK_NAME \
            --region $REGION \
            --max-items 10
        exit 1
    fi
else
    aws cloudformation update-stack \
        --stack-name $STACK_NAME \
        --template-body file://$TEMPLATE_FILE \
        --parameters file://$PARAMETERS_FILE \
        --capabilities CAPABILITY_IAM \
        --region $REGION 2>&1 | tee /tmp/update-output.txt

    if grep -q "No updates are to be performed" /tmp/update-output.txt; then
        echo -e "${YELLOW}No updates needed - stack is already up to date${NC}"
    else
        echo -e "${GREEN}✓ Stack update initiated${NC}"
        echo ""
        echo -e "${YELLOW}Waiting for stack update to complete...${NC}"

        aws cloudformation wait stack-update-complete \
            --stack-name $STACK_NAME \
            --region $REGION

        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✓ Stack updated successfully!${NC}"
        else
            echo -e "${RED}✗ Stack update failed${NC}"
            exit 1
        fi
    fi
fi

echo ""
echo -e "${YELLOW}Step 4: Retrieving stack outputs...${NC}"
OUTPUTS=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs' \
    --output table)

echo "$OUTPUTS"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Extract specific outputs
APP_URL=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`ApplicationURL`].OutputValue' \
    --output text)

PUBLIC_IP=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`PublicIP`].OutputValue' \
    --output text)

SSH_CMD=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`SSHCommand`].OutputValue' \
    --output text)

echo -e "${GREEN}Application URL:${NC} $APP_URL"
echo -e "${GREEN}Public IP:${NC} $PUBLIC_IP"
echo -e "${GREEN}SSH Command:${NC} $SSH_CMD"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo "1. Upload your application code to the EC2 instance"
echo "2. Update Azure AD redirect URI to: $APP_URL/oauth/callback"
echo "3. Access your application at: $APP_URL"
echo ""
echo -e "${YELLOW}To monitor deployment logs:${NC}"
echo "ssh -i your-key.pem ec2-user@$PUBLIC_IP 'tail -f /var/log/user-data.log'"
