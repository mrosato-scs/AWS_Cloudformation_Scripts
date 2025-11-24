# SCS Time Management - Quick Start Guide

## Interactive Deployment (Recommended)

The interactive scripts will prompt you for region and domain name, and automatically tag all resources with a unique deployment ID for easy cleanup.

### Windows (PowerShell)

```powershell
.\deploy-scs-time-management.ps1
```

### Linux/Mac (Bash)

```bash
./deploy-scs-time-management-interactive.sh
```

The script will ask you for:
1. **AWS Region** - Select from list or enter custom
2. **Domain Name** - Your application domain (e.g., time.staging.strategicclaims.global)
3. **Stack Name** - Auto-generated or custom
4. **Confirmation** - Review and confirm deployment

### What Gets Tagged

Every deployment creates unique tags for easy identification and cleanup:

- **DeploymentId**: `scs-YYYYMMDD-HHMMSS` (unique timestamp)
- **Domain**: Your domain name
- **StackName**: CloudFormation stack name
- **Project**: SCS_Time_Management
- **Owner**: Your username
- **ManagedBy**: CloudFormation

## Deployment Process

1. Script validates template
2. Checks if stack exists
3. Creates/updates stack with your parameters
4. Waits for completion (10-15 minutes)
5. Displays outputs including:
   - Application URL (HTTPS)
   - Public IP address
   - Deployment ID
   - SSH command

## After Deployment

### 1. Upload Application Code (if not using Git)

```bash
# Create tarball
tar -czf app.tar.gz /path/to/your/app

# Upload to EC2
scp -i your-key.pem app.tar.gz ec2-user@<PUBLIC_IP>:/opt/scs_time_management/

# SSH and deploy
ssh -i your-key.pem ec2-user@<PUBLIC_IP>
cd /opt/scs_time_management
tar -xzf app.tar.gz
sudo /usr/local/bin/docker-compose up -d --build
```

### 2. Update Azure AD

1. Go to Azure Portal → App Registrations
2. Find your app
3. Go to Authentication
4. Add redirect URI: `https://your-domain.com/oauth/callback`
5. Save

### 3. Access Application

Visit: `https://your-domain.com`

## Listing Deployments

### Windows

```powershell
.\destroy-scs-deployment.ps1
```

### Linux/Mac

```bash
./destroy-scs-deployment.sh
```

This will list all SCS Time Management deployments across all regions with their:
- Stack name
- Region
- Status
- Creation time
- Deployment ID
- Domain

## Destroying a Deployment

### By Stack Name

```powershell
# Windows
.\destroy-scs-deployment.ps1 -StackName scs-time-mgmt-20251122 -Region us-west-2

# Linux/Mac
./destroy-scs-deployment.sh -s scs-time-mgmt-20251122 -r us-west-2
```

### By Deployment ID

```powershell
# Windows
.\destroy-scs-deployment.ps1 -DeploymentId scs-20251122-120000 -Region us-west-2

# Linux/Mac
./destroy-scs-deployment.sh -d scs-20251122-120000 -r us-west-2
```

The destroy script will:
1. Find the stack (by name or deployment ID)
2. Show stack details and resources
3. Ask for confirmation (twice!)
4. Delete all resources
5. Wait for completion
6. Verify cleanup

## Example Session

```
========================================
SCS Time Management Deployment
========================================

Deployment ID: scs-20251122-120534

Configuration:

Available AWS Regions:
  1. us-east-1 (N. Virginia)
  2. us-east-2 (Ohio)
  3. us-west-1 (N. California)
  4. us-west-2 (Oregon)
  5. eu-west-1 (Ireland)
  6. eu-central-1 (Frankfurt)
  7. ap-southeast-1 (Singapore)
  8. Custom region

Select region (1-8) [default: 4]: 4
Selected Region: us-west-2

Enter domain name: time.staging.strategicclaims.global
Enter stack name [default: scs-time-mgmt-20251122]:

Deployment Summary:
  Stack Name: scs-time-mgmt-20251122
  Region: us-west-2
  Domain: time.staging.strategicclaims.global
  Deployment ID: scs-20251122-120534

Proceed with deployment? (yes/no): yes

Step 1: Validating CloudFormation template...
✓ Template validation successful

Step 2: Checking if stack already exists...
Creating new stack: scs-time-mgmt-20251122

Step 3: Deploying CloudFormation stack...
✓ Stack creation initiated

Waiting for stack creation to complete...
This may take 10-15 minutes...

✓ Stack created successfully!

========================================
Deployment Complete!
========================================

Application URL: https://time.staging.strategicclaims.global
Public IP: 35.89.244.181
Deployment ID: scs-20251122-120534

Next Steps:
1. Upload your application code to the EC2 instance
2. Update Azure AD redirect URI to: https://time.staging.strategicclaims.global/oauth/callback
3. Access your application at: https://time.staging.strategicclaims.global

To destroy this deployment:
.\destroy-scs-deployment.ps1 -DeploymentId scs-20251122-120534 -Region us-west-2
```

## Monitoring

### Check Deployment Logs

```bash
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'tail -f /var/log/user-data.log'
```

### Check Application Logs

```bash
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'sudo docker logs -f scs_time_management_app'
```

### Check Stack Status

```bash
aws cloudformation describe-stacks \
    --stack-name scs-time-mgmt-20251122 \
    --region us-west-2
```

## Finding Resources by Tags

### Find all resources for a deployment

```bash
# By Deployment ID
aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=DeploymentId,Values=scs-20251122-120534 \
    --region us-west-2

# By Domain
aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=Domain,Values=time.staging.strategicclaims.global \
    --region us-west-2

# By Stack Name
aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=StackName,Values=scs-time-mgmt-20251122 \
    --region us-west-2
```

## Troubleshooting

### Stack Creation Failed

```bash
# View recent stack events
aws cloudformation describe-stack-events \
    --stack-name scs-time-mgmt-20251122 \
    --region us-west-2 \
    --max-items 20
```

### DNS Not Working

```bash
# Check Route53 record
aws route53 list-resource-record-sets \
    --hosted-zone-id Z0946189VYAHHY159CLB \
    --query "ResourceRecordSets[?Name=='your-domain.com.']"
```

### SSL Certificate Issues

```bash
# SSH to instance
ssh -i your-key.pem ec2-user@<PUBLIC_IP>

# Check acme.sh logs
sudo cat /root/.acme.sh/acme.sh.log

# Manually renew
sudo /root/.acme.sh/acme.sh --renew -d your-domain.com --force
```

## Cost Management

### Estimated Monthly Costs
- EC2 t3.medium: ~$30
- EBS 30GB: ~$3
- Elastic IP: Free (when attached)
- Route53: $0.50
- **Total**: ~$35/month

### To Reduce Costs
1. Use smaller instance (t3.small)
2. Schedule instance stop/start
3. Delete unused deployments

## Best Practices

1. **Always use unique deployment IDs** - They're auto-generated for you
2. **Test deployments in dev/staging first** - Before production
3. **Keep track of deployment IDs** - For easy cleanup
4. **Regular backups** - Backup PostgreSQL database
5. **Monitor costs** - Set up AWS budgets and alerts
6. **Clean up old deployments** - Use destroy script

## Support

For issues:
1. Check CloudFormation events
2. Review deployment logs: `/var/log/user-data.log`
3. Check application logs: `docker logs scs_time_management_app`
4. Verify tags are correctly applied
5. Check README.md for detailed troubleshooting
