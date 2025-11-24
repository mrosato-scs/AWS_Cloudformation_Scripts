# SCS Time Management System - CloudFormation Deployment

This CloudFormation template automates the complete deployment of the SCS Time Management System with HTTPS, including:

- EC2 instance configuration
- Docker and Docker Compose installation
- Nginx reverse proxy setup
- Let's Encrypt SSL certificate (automatic)
- Route53 DNS configuration
- Security group configuration
- IAM roles for CloudWatch and SSM

## Files Included

1. **scs-time-management-deployment.yaml** - Main CloudFormation template
2. **scs-time-management-parameters.json** - Parameter values file
3. **deploy-scs-time-management.sh** - Bash deployment script (Linux/Mac)
4. **deploy-scs-time-management.ps1** - PowerShell deployment script (Windows)
5. **SCS-DEPLOYMENT-README.md** - This file

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** installed and configured
3. **EC2 Key Pair** created in the target region
4. **Route53 Hosted Zone** for your domain
5. **Azure AD App Registration** with:
   - Client ID
   - Client Secret
   - Tenant ID
   - Redirect URI configured
6. **SMTP Credentials** for email notifications

## Pre-Deployment Configuration

### Step 1: Update Parameters File

Edit `scs-time-management-parameters.json` with your values:

```json
{
  "ParameterKey": "KeyPairName",
  "ParameterValue": "your-ec2-key-pair-name"
},
{
  "ParameterKey": "DomainName",
  "ParameterValue": "your-domain.example.com"
},
{
  "ParameterKey": "HostedZoneId",
  "ParameterValue": "Z0123456789ABC"
},
{
  "ParameterKey": "AzureClientId",
  "ParameterValue": "your-azure-client-id"
},
{
  "ParameterKey": "AzureClientSecret",
  "ParameterValue": "your-azure-client-secret"
},
{
  "ParameterKey": "AzureTenantId",
  "ParameterValue": "your-azure-tenant-id"
},
{
  "ParameterKey": "SMTPUsername",
  "ParameterValue": "your-smtp-username"
},
{
  "ParameterKey": "SMTPPassword",
  "ParameterValue": "your-smtp-password"
},
{
  "ParameterKey": "SMTPFromEmail",
  "ParameterValue": "noreply@example.com"
}
```

### Step 2: Prepare Application Code

You have two options:

**Option A: Git Repository (Recommended)**
- Update the `GitRepoURL` parameter with your repository URL
- Ensure the repo contains:
  - `Dockerfile`
  - `docker-compose.yml` (will be generated if not present)
  - `requirements.txt`
  - Application source code

**Option B: Manual Upload**
- Leave `GitRepoURL` empty
- After stack creation, upload code to `/opt/scs_time_management/`

## Deployment Instructions

### Using Bash (Linux/Mac)

```bash
# Make the script executable
chmod +x deploy-scs-time-management.sh

# Run the deployment
./deploy-scs-time-management.sh
```

### Using PowerShell (Windows)

```powershell
# Run the deployment
.\deploy-scs-time-management.ps1
```

### Using AWS CLI Directly

```bash
# Validate template
aws cloudformation validate-template \
    --template-body file://scs-time-management-deployment.yaml \
    --region us-west-2

# Create stack
aws cloudformation create-stack \
    --stack-name scs-time-management-prod \
    --template-body file://scs-time-management-deployment.yaml \
    --parameters file://scs-time-management-parameters.json \
    --capabilities CAPABILITY_IAM \
    --region us-west-2

# Monitor stack creation
aws cloudformation wait stack-create-complete \
    --stack-name scs-time-management-prod \
    --region us-west-2

# Get outputs
aws cloudformation describe-stacks \
    --stack-name scs-time-management-prod \
    --region us-west-2 \
    --query 'Stacks[0].Outputs'
```

## What Gets Deployed

### Infrastructure

1. **EC2 Instance**
   - Type: t3.medium (configurable)
   - OS: Amazon Linux 2
   - Storage: 30GB gp3 EBS volume
   - Elastic IP attached

2. **Security Group**
   - Port 22 (SSH) - Configurable CIDR
   - Port 80 (HTTP) - 0.0.0.0/0
   - Port 443 (HTTPS) - 0.0.0.0/0

3. **IAM Role**
   - CloudWatch Agent access
   - AWS Systems Manager access

4. **Route53 DNS Record**
   - A record pointing to EC2 Elastic IP

### Software Stack

1. **Docker & Docker Compose**
   - Latest Docker from Amazon Linux Extras
   - Docker Compose v2.x

2. **Nginx**
   - Latest from Amazon Linux Extras
   - Configured as reverse proxy
   - HTTP to HTTPS redirect

3. **acme.sh**
   - Let's Encrypt SSL certificate
   - Auto-renewal configured

4. **Application Containers**
   - PostgreSQL 15 (Alpine)
   - Reflex application

## Post-Deployment Steps

### Step 1: Verify Deployment

```bash
# SSH to instance
ssh -i your-key.pem ec2-user@<PUBLIC_IP>

# Check deployment logs
tail -f /var/log/user-data.log

# Check Docker containers
sudo docker ps

# Check Nginx status
sudo systemctl status nginx
```

### Step 2: Upload Application Code (if not using Git)

```bash
# Create tarball of your application
tar -czf app.tar.gz /path/to/your/app

# Upload to EC2
scp -i your-key.pem app.tar.gz ec2-user@<PUBLIC_IP>:/opt/scs_time_management/

# SSH and extract
ssh -i your-key.pem ec2-user@<PUBLIC_IP>
cd /opt/scs_time_management
tar -xzf app.tar.gz

# Build and start containers
sudo /usr/local/bin/docker-compose up -d --build
```

### Step 3: Update Azure AD

1. Go to Azure Portal: https://portal.azure.com
2. Navigate to Azure Active Directory → App Registrations
3. Find your application
4. Go to Authentication
5. Add redirect URI: `https://your-domain.example.com/oauth/callback`
6. Save changes

### Step 4: Test Application

1. Access: `https://your-domain.example.com`
2. Verify SSL certificate is valid
3. Test Azure AD login
4. Verify all features work

## Monitoring and Maintenance

### View Logs

```bash
# User data (deployment) logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'tail -f /var/log/user-data.log'

# Application logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'sudo docker logs -f scs_time_management_app'

# Nginx logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'sudo tail -f /var/log/nginx/error.log'
```

### Restart Application

```bash
ssh -i your-key.pem ec2-user@<PUBLIC_IP>
cd /opt/scs_time_management
sudo /usr/local/bin/docker-compose restart
```

### Certificate Renewal

The SSL certificate auto-renews via cron job. To manually renew:

```bash
ssh -i your-key.pem ec2-user@<PUBLIC_IP>
sudo /root/.acme.sh/acme.sh --renew -d your-domain.example.com --force
```

## Stack Outputs

After deployment, the following outputs are available:

- **ApplicationURL** - HTTPS URL for the application
- **PublicIP** - Public IP address
- **ElasticIP** - Elastic IP (static)
- **InstanceId** - EC2 instance ID
- **SecurityGroupId** - Security group ID
- **SSHCommand** - Command to SSH to instance

## Updating the Stack

To update an existing stack:

```bash
# Modify parameters if needed
vim scs-time-management-parameters.json

# Run deployment script (it detects existing stack)
./deploy-scs-time-management.sh

# Or use AWS CLI
aws cloudformation update-stack \
    --stack-name scs-time-management-prod \
    --template-body file://scs-time-management-deployment.yaml \
    --parameters file://scs-time-management-parameters.json \
    --capabilities CAPABILITY_IAM \
    --region us-west-2
```

## Deleting the Stack

⚠️ **Warning**: This will delete all resources including data!

```bash
aws cloudformation delete-stack \
    --stack-name scs-time-management-prod \
    --region us-west-2
```

## Troubleshooting

### Stack Creation Failed

```bash
# Check stack events
aws cloudformation describe-stack-events \
    --stack-name scs-time-management-prod \
    --region us-west-2

# Check user-data logs on instance (if instance created)
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'cat /var/log/user-data.log'
```

### SSL Certificate Issues

```bash
# Check acme.sh logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP>
sudo cat /root/.acme.sh/acme.sh.log

# Manually obtain certificate
sudo /root/.acme.sh/acme.sh --issue \
    -d your-domain.example.com \
    -w /var/www/certbot \
    --server letsencrypt \
    --force
```

### Application Not Starting

```bash
# Check Docker logs
sudo docker logs scs_time_management_app

# Check if containers are running
sudo docker ps -a

# Rebuild containers
cd /opt/scs_time_management
sudo /usr/local/bin/docker-compose down
sudo /usr/local/bin/docker-compose up -d --build
```

### DNS Not Resolving

```bash
# Check Route53 record
aws route53 list-resource-record-sets \
    --hosted-zone-id <YOUR_ZONE_ID> \
    --query "ResourceRecordSets[?Name=='your-domain.example.com.']"

# Test DNS resolution
nslookup your-domain.example.com 8.8.8.8
```

## Cost Estimation

Approximate monthly costs (us-west-2):

- EC2 t3.medium: ~$30/month
- EBS 30GB gp3: ~$3/month
- Elastic IP (if attached): Free
- Data transfer: Variable
- Route53: $0.50/month (hosted zone)

**Total**: ~$35-40/month (excluding data transfer)

## Security Best Practices

1. **Restrict SSH Access**: Update `SSHAccessCIDR` parameter to your IP
2. **Use AWS Systems Manager**: Consider using Session Manager instead of SSH
3. **Enable CloudWatch Logs**: Monitor application and system logs
4. **Regular Updates**: Keep system packages updated
5. **Backup Data**: Regular backups of PostgreSQL database
6. **Secrets Management**: Consider AWS Secrets Manager for sensitive data

## Support

For issues or questions:
1. Check CloudFormation stack events
2. Review `/var/log/user-data.log` on the instance
3. Check Docker container logs
4. Review Nginx error logs

## Version History

- **v1.0** - Initial release with full automation
  - EC2 instance setup
  - Docker/Docker Compose installation
  - Nginx reverse proxy
  - Let's Encrypt SSL
  - Route53 DNS
  - Application deployment

## License

Copyright Strategic Claims Services. All rights reserved.
