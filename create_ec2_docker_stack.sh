#!/bin/bash
set -euo pipefail

# ============================================
# Interactive region selection
# ============================================

# Get list of regions
echo "🌍 Fetching available AWS regions..."
REGIONS=$(aws ec2 describe-regions --query "Regions[].RegionName" --output text | tr '\t' '\n')

echo
echo "Available AWS Regions:"
echo "----------------------"
i=1
declare -a REGION_LIST
for region in $REGIONS; do
  echo "[$i] $region"
  REGION_LIST[$i]=$region
  ((i++))
done

echo
read -p "Enter the number of the region you want to use: " REGION_INDEX
REGION=${REGION_LIST[$REGION_INDEX]}

if [ -z "$REGION" ]; then
  echo "❌ Invalid selection. Exiting."
  exit 1
fi

echo
echo "✅ Selected region: $REGION"
echo

# ============================================
# Setup defaults
# ============================================
KEY_NAME="docker-key-$(date +%Y%m%d%H%M%S)"
STACK_NAME="ec2-docker-stack"
TEMPLATE_FILE="ec2-docker.yml"

echo "Key pair name : $KEY_NAME"
echo "Stack name    : $STACK_NAME"
echo "Template file : $TEMPLATE_FILE"
echo

# ============================================
# Pre-checks
# ============================================
if ! command -v aws >/dev/null 2>&1; then
  echo "❌ AWS CLI is not installed or not in PATH."
  exit 1
fi

# Check credentials
if ! aws sts get-caller-identity --region "$REGION" >/dev/null 2>&1; then
  echo "❌ AWS credentials are not configured or invalid."
  echo "Run: aws configure"
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "❌ 'jq' is required but not installed."
  exit 1
fi

# ============================================
# Get default VPC ID (for the Security Group)
# ============================================
echo "🔎 Looking up default VPC in region $REGION ..."
DEFAULT_VPC_ID=$(aws ec2 describe-vpcs \
  --region "$REGION" \
  --filters "Name=isDefault,Values=true" \
  --query 'Vpcs[0].VpcId' \
  --output text)

if [ "$DEFAULT_VPC_ID" = "None" ] || [ -z "$DEFAULT_VPC_ID" ]; then
  echo "❌ No default VPC found in region $REGION. Please specify a VPC manually."
  exit 1
fi

echo "   Default VPC: $DEFAULT_VPC_ID"
echo

# ============================================
# Create EC2 key pair and save PEM file
# ============================================
PEM_FILE="${KEY_NAME}.pem"

if [ -f "$PEM_FILE" ]; then
  echo "⚠️  PEM file $PEM_FILE already exists. Not overwriting."
else
  echo "🔐 Creating EC2 key pair '$KEY_NAME' in region $REGION ..."
  aws ec2 create-key-pair \
    --region "$REGION" \
    --key-name "$KEY_NAME" \
    --key-type rsa \
    --key-format pem \
    --query 'KeyMaterial' \
    --output text > "$PEM_FILE"

  chmod 400 "$PEM_FILE"
  echo "   Saved private key to: $PEM_FILE"
  echo
fi

# ============================================
# Generate CloudFormation template file
# ============================================
echo "📝 Generating CloudFormation template: $TEMPLATE_FILE"

cat > "$TEMPLATE_FILE" <<'EOF'
AWSTemplateFormatVersion: '2010-09-09'
Description: EC2 instance with Docker installed

Parameters:
  KeyName:
    Type: AWS::EC2::KeyPair::KeyName
    Description: Name of an existing EC2 KeyPair to enable SSH access
  VpcId:
    Type: AWS::EC2::VPC::Id
    Description: VPC where the instance and security group will be created
  InstanceType:
    Type: String
    Default: t3.micro
    AllowedValues:
      - t2.micro
      - t3.micro
      - t3.small
      - t3.medium
    Description: EC2 instance type
  SSHLocation:
    Type: String
    Default: 0.0.0.0/0
    Description: The IP range that can be used to SSH to the EC2 instance
  LatestAmiId:
    Type: AWS::SSM::Parameter::Value<AWS::EC2::Image::Id>
    Default: /aws/service/ami-amazon-linux-latest/amzn2-ami-hvm-x86_64-gp2

Resources:
  InstanceSecurityGroup:
    Type: AWS::EC2::SecurityGroup
    Properties:
      GroupDescription: Enable SSH and app access
      VpcId: !Ref VpcId
      SecurityGroupIngress:
        - IpProtocol: tcp
          FromPort: 22
          ToPort: 22
          CidrIp: !Ref SSHLocation
        - IpProtocol: tcp
          FromPort: 8080
          ToPort: 8080
          CidrIp: 0.0.0.0/0

  DockerInstanceRole:
    Type: AWS::IAM::Role
    Properties:
      AssumeRolePolicyDocument:
        Version: '2012-10-17'
        Statement:
          - Effect: Allow
            Principal:
              Service:
                - ec2.amazonaws.com
            Action:
              - sts:AssumeRole
      ManagedPolicyArns:
        - arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
        - arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy
      Path: "/"

  DockerInstanceProfile:
    Type: AWS::IAM::InstanceProfile
    Properties:
      Path: "/"
      Roles:
        - !Ref DockerInstanceRole

  DockerEC2Instance:
    Type: AWS::EC2::Instance
    Properties:
      InstanceType: !Ref InstanceType
      ImageId: !Ref LatestAmiId
      KeyName: !Ref KeyName
      SecurityGroupIds:
        - !Ref InstanceSecurityGroup
      IamInstanceProfile: !Ref DockerInstanceProfile
      UserData:
        Fn::Base64: !Sub |
          #!/bin/bash
          yum update -y
          amazon-linux-extras install docker -y || yum install -y docker
          systemctl start docker
          systemctl enable docker
          usermod -aG docker ec2-user
          docker run -d -p 8080:80 --name hello-nginx nginx
          echo "Docker installed successfully on $(hostname)" > /var/log/docker-install.log

Outputs:
  InstanceId:
    Description: EC2 Instance ID
    Value: !Ref DockerEC2Instance
  PublicIP:
    Description: Public IP address of the EC2 instance
    Value: !GetAtt DockerEC2Instance.PublicIp
  SSHCommand:
    Description: Example SSH command
    Value: !Sub "ssh -i ${KeyName}.pem ec2-user@${DockerEC2Instance.PublicDnsName}"
  TestAppURL:
    Description: Test Nginx container URL
    Value: !Sub "http://${DockerEC2Instance.PublicDnsName}:8080"
EOF

echo "   Template written."
echo

# ============================================
# Create CloudFormation stack
# ============================================
echo "🚀 Creating CloudFormation stack: $STACK_NAME"

aws cloudformation create-stack \
  --region "$REGION" \
  --stack-name "$STACK_NAME" \
  --template-body "file://$TEMPLATE_FILE" \
  --capabilities CAPABILITY_NAMED_IAM \
  --parameters \
      ParameterKey=KeyName,ParameterValue="$KEY_NAME" \
      ParameterKey=VpcId,ParameterValue="$DEFAULT_VPC_ID"

echo
echo "✅ Stack creation initiated in region: $REGION"
echo "   Watch progress with:"
echo "     aws cloudformation describe-stacks --region $REGION --stack-name $STACK_NAME"
echo
echo "🔑 When complete, SSH with:"
echo "     ssh -i $PEM_FILE ec2-user@<PublicDnsNameFromOutputs>"
