#!/bin/bash

# SCS Time Management CloudFormation Deployment Script (Interactive)
# This script deploys the complete SCS Time Management system to AWS

set -e

TEMPLATE_FILE="scs-time-management-deployment.yaml"
PARAMETERS_FILE="scs-time-management-parameters.json"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}SCS Time Management Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Generate unique deployment ID
DEPLOYMENT_ID="scs-$(date +%Y%m%d-%H%M%S)"
echo -e "${CYAN}Deployment ID: $DEPLOYMENT_ID${NC}"
echo ""

# Interactive prompts
echo -e "${YELLOW}Configuration:${NC}"
echo ""

# Prompt for region
echo -e "${CYAN}Available AWS Regions:${NC}"
echo "  1. us-east-1 (N. Virginia)"
echo "  2. us-east-2 (Ohio)"
echo "  3. us-west-1 (N. California)"
echo "  4. us-west-2 (Oregon)"
echo "  5. eu-west-1 (Ireland)"
echo "  6. eu-central-1 (Frankfurt)"
echo "  7. ap-southeast-1 (Singapore)"
echo "  8. Custom region"
echo ""
read -p "Select region (1-8) [default: 4]: " region_choice

case "$region_choice" in
    1) REGION="us-east-1" ;;
    2) REGION="us-east-2" ;;
    3) REGION="us-west-1" ;;
    4) REGION="us-west-2" ;;
    5) REGION="eu-west-1" ;;
    6) REGION="eu-central-1" ;;
    7) REGION="ap-southeast-1" ;;
    8) read -p "Enter custom region: " REGION ;;
    "") REGION="us-west-2" ;;
    *) echo -e "${YELLOW}Invalid selection. Using default: us-west-2${NC}"; REGION="us-west-2" ;;
esac

echo -e "${GREEN}Selected Region: $REGION${NC}"
echo ""

# Prompt for domain name
read -p "Enter domain name (e.g., time.staging.strategicclaims.global): " DOMAIN_NAME
if [ -z "$DOMAIN_NAME" ]; then
    echo -e "${RED}Error: Domain name is required${NC}"
    exit 1
fi

# Prompt for stack name
DEFAULT_STACK_NAME="scs-time-mgmt-$(date +%Y%m%d)"
read -p "Enter stack name [default: $DEFAULT_STACK_NAME]: " STACK_NAME
if [ -z "$STACK_NAME" ]; then
    STACK_NAME="$DEFAULT_STACK_NAME"
fi

echo ""
echo -e "${YELLOW}Deployment Summary:${NC}"
echo -e "  Stack Name: ${CYAN}$STACK_NAME${NC}"
echo -e "  Region: ${CYAN}$REGION${NC}"
echo -e "  Domain: ${CYAN}$DOMAIN_NAME${NC}"
echo -e "  Deployment ID: ${CYAN}$DEPLOYMENT_ID${NC}"
echo ""

read -p "Proceed with deployment? (yes/no): " confirm
if [ "$confirm" != "yes" ] && [ "$confirm" != "y" ]; then
    echo -e "${YELLOW}Deployment cancelled${NC}"
    exit 0
fi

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
echo -e "${YELLOW}Step 3: Preparing parameters...${NC}"

# Update parameters with domain name
TEMP_PARAMS="/tmp/scs-params-$DEPLOYMENT_ID.json"
jq --arg domain "$DOMAIN_NAME" \
   '(.[] | select(.ParameterKey=="DomainName") | .ParameterValue) |= $domain' \
   $PARAMETERS_FILE > $TEMP_PARAMS

echo -e "${GREEN}✓ Parameters prepared${NC}"

echo ""
echo -e "${YELLOW}Step 4: Deploying CloudFormation stack...${NC}"

if [ "$OPERATION" = "create-stack" ]; then
    aws cloudformation create-stack \
        --stack-name $STACK_NAME \
        --template-body file://$TEMPLATE_FILE \
        --parameters file://$TEMP_PARAMS \
        --capabilities CAPABILITY_IAM \
        --region $REGION \
        --tags \
            Key=Project,Value=SCS_Time_Management \
            Key=ManagedBy,Value=CloudFormation \
            Key=Environment,Value=Production \
            Key=DeploymentId,Value=$DEPLOYMENT_ID \
            Key=Domain,Value=$DOMAIN_NAME \
            Key=Owner,Value=$USER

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
        --parameters file://$TEMP_PARAMS \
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

# Cleanup temp file
rm -f $TEMP_PARAMS

echo ""
echo -e "${YELLOW}Step 5: Retrieving stack outputs...${NC}"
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

echo -e "${GREEN}Application URL:${NC} $APP_URL"
echo -e "${GREEN}Public IP:${NC} $PUBLIC_IP"
echo -e "${GREEN}Deployment ID:${NC} $DEPLOYMENT_ID"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo "1. Upload your application code to the EC2 instance"
echo "2. Update Azure AD redirect URI to: $APP_URL/oauth/callback"
echo "3. Access your application at: $APP_URL"
echo ""
echo -e "${YELLOW}To monitor deployment logs:${NC}"
echo "ssh -i your-key.pem ec2-user@$PUBLIC_IP 'tail -f /var/log/user-data.log'"
echo ""
echo -e "${YELLOW}To destroy this deployment:${NC}"
echo "./destroy-scs-deployment.sh -s $STACK_NAME -r $REGION"
echo "OR"
echo "./destroy-scs-deployment.sh -d $DEPLOYMENT_ID -r $REGION"
