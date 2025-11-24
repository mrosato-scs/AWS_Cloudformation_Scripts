# CloudFormation Deployer Agent

An autonomous Claude agent that deploys web applications to AWS with complete HTTPS, Docker, Nginx, and OAuth configuration.

## Overview

This Claude agent automates the entire process of deploying web applications to AWS, from gathering requirements to creating infrastructure and verifying deployment. It handles all the complexity of CloudFormation, SSL certificates, DNS configuration, and security best practices.

## What It Does

The agent can:

1. **Deploy New Applications**
   - Interactively gather project requirements
   - Generate complete CloudFormation configurations
   - Create deployment and cleanup scripts
   - Deploy to AWS and monitor progress
   - Verify SSL certificates and application health

2. **Manage Existing Deployments**
   - List all deployments across regions
   - Show deployment details and resources
   - Provide access information and URLs

3. **Clean Up Resources**
   - Find deployments by ID or name
   - Show all resources that will be deleted
   - Safely destroy with double confirmation
   - Verify complete cleanup

4. **Generate Configurations**
   - Create files without deploying
   - Generate project-specific documentation
   - Customize for different frameworks

## How to Use

### Option 1: Use the Agent Directly

In Claude Code or Claude Desktop, invoke the agent:

```
@cloudformation-deployer deploy my Django application
```

or

```
@cloudformation-deployer list my deployments
```

### Option 2: Use as a Task Agent

From your code, you can spawn the agent:

```python
# This would be in your automation scripts
agent = Task(
    subagent_type="cloudformation-deployer",
    prompt="Deploy a new Reflex application called 'analytics-dashboard' to analytics.company.com"
)
```

### Option 3: Interactive Mode

Just invoke the agent and it will guide you:

```
@cloudformation-deployer
```

The agent will ask:
- What would you like to do?
  1. Deploy a new application
  2. List existing deployments
  3. Destroy a deployment
  4. Generate configuration only

## Example Conversations

### Deploying a New Application

```
User: @cloudformation-deployer deploy a Django application

Agent: I'll help you deploy a Django application to AWS. Let me gather some
information about your project.

What is your project name? (lowercase, alphanumeric with hyphens)

User: company-portal

Agent: Great! And what domain will this application use?
(e.g., portal.company.com)

User: portal.company.com

Agent: Which AWS region would you prefer?
1. us-east-1 (N. Virginia)
2. us-east-2 (Ohio)
3. us-west-1 (N. California)
4. us-west-2 (Oregon)
...

User: 4

Agent: What EC2 instance size?
1. t3.small (2 vCPU, 2GB RAM) - Dev/Test (~$18/month)
2. t3.medium (2 vCPU, 4GB RAM) - Staging (~$33/month)
3. t3.large (2 vCPU, 8GB RAM) - Production (~$63/month)
...

[Agent continues gathering requirements]

Agent: Here's what I'll create for you:

Infrastructure:
- EC2 instance (t3.medium) in us-west-2
- PostgreSQL database in Docker
- Nginx reverse proxy with SSL/TLS
- Route53 DNS record for portal.company.com
- Security groups (SSH, HTTP, HTTPS)
- Elastic IP for static addressing

Software Stack:
- Docker and Docker Compose
- Django application
- Let's Encrypt SSL certificate
- Automatic certificate renewal
- CloudWatch monitoring

Tagging:
- DeploymentId: company-portal-20251122-143000
- All resources tagged for easy cleanup

Estimated monthly cost: ~$33/month
Deployment time: ~15 minutes

Shall I proceed with generating the configuration?

User: yes

Agent: ✅ Generating CloudFormation template...
✅ Creating deployment scripts...
✅ Configuring Docker Compose...
✅ Setting up Nginx with SSL...
✅ Generating documentation...

Files created in: C:\_rosato_code\_AWS_Cloudformation_Scripts\

- company-portal-deployment.yaml
- deploy-company-portal.ps1
- deploy-company-portal.sh
- destroy-company-portal.ps1
- destroy-company-portal.sh
- docker-compose.yml
- nginx.conf.template
- company-portal-README.md

Would you like me to proceed with the actual AWS deployment now?

User: yes

Agent: 🚀 Starting AWS deployment...

✅ Validating CloudFormation template
✅ Checking AWS credentials
✅ Verifying Route53 hosted zone
✅ Creating CloudFormation stack: company-portal-20251122

Deployment in progress... (this takes ~15 minutes)

[10 minutes later]

✅ EC2 instance created: i-0abc123def456789
✅ Elastic IP allocated: 54.123.45.67
✅ DNS record created: portal.company.com → 54.123.45.67
✅ UserData script running (installing Docker, Nginx, SSL)...

[5 minutes later]

✅ SSL certificate obtained from Let's Encrypt
✅ Nginx configured with HTTPS
✅ Application containers started
✅ Health check passed

========================================
🎉 Deployment Complete!
========================================

Application URL: https://portal.company.com
Public IP: 54.123.45.67
Deployment ID: company-portal-20251122-143000

SSH Access:
ssh -i your-key.pem ec2-user@54.123.45.67

Next Steps:
1. Update your application .env file with database credentials
2. Configure OAuth redirect URI: https://portal.company.com/oauth/callback
3. Access your application at: https://portal.company.com

To destroy this deployment:
./destroy-company-portal.sh -d company-portal-20251122-143000
```

### Listing Deployments

```
User: @cloudformation-deployer list my deployments

Agent: Searching for CloudFormation deployments across all regions...

Found 3 deployments:

┌──────────────────────┬───────────┬────────────────────────────────┬───────────────┐
│ Deployment ID        │ Region    │ Domain                         │ Status        │
├──────────────────────┼───────────┼────────────────────────────────┼───────────────┤
│ scs-20251121-120000  │ us-west-2 │ time.staging.strategicclaims..│ CREATE_COMPLETE│
│ portal-20251122-143  │ us-west-2 │ portal.company.com            │ CREATE_COMPLETE│
│ analytics-20251120   │ eu-west-1 │ analytics.company.com         │ CREATE_COMPLETE│
└──────────────────────┴───────────┴────────────────────────────────┴───────────────┘

Total monthly cost: ~$99

Would you like details on any deployment?
```

### Destroying a Deployment

```
User: @cloudformation-deployer destroy company-portal-20251122-143000

Agent: Found deployment: company-portal-20251122-143000

Stack Details:
- Stack Name: company-portal-stack
- Region: us-west-2
- Domain: portal.company.com
- Created: 2025-11-22 14:30:00

Resources that will be deleted:
┌────────────────────────────┬──────────────────────────┐
│ Resource Type              │ Resource ID              │
├────────────────────────────┼──────────────────────────┤
│ AWS::EC2::Instance         │ i-0abc123def456789       │
│ AWS::EC2::EIP              │ eipalloc-0xyz789         │
│ AWS::EC2::SecurityGroup    │ sg-0def456               │
│ AWS::Route53::RecordSet    │ portal.company.com       │
│ AWS::IAM::Role             │ portal-ec2-role          │
└────────────────────────────┴──────────────────────────┘

⚠️ WARNING: This will permanently delete:
- EC2 instance and all data
- Elastic IP address
- Route53 DNS record
- Security groups
- IAM roles

This action cannot be undone!

Type 'DELETE company-portal-20251122-143000' to confirm:

User: DELETE company-portal-20251122-143000

Agent: Final confirmation required.
Are you absolutely sure? (yes/no):

User: yes

Agent: 🗑️ Deleting deployment...

✅ Initiated stack deletion
⏳ Waiting for resources to be deleted...

✅ EC2 instance terminated
✅ Elastic IP released
✅ Security group deleted
✅ Route53 record removed
✅ IAM role deleted
✅ Stack deleted successfully

Cleanup complete! All resources have been removed.

Verified:
✅ No orphaned volumes
✅ No orphaned snapshots
✅ DNS record removed
```

## Features

### Intelligent Requirement Gathering
- Interactive prompts with sensible defaults
- Validation of all inputs
- Cost estimation based on selections
- Framework-specific configuration

### Complete Infrastructure
- EC2 instances with proper sizing
- Security groups with minimal ports
- Elastic IPs for static addressing
- Route53 DNS management
- IAM roles for monitoring

### Production-Ready Security
- Let's Encrypt SSL certificates
- TLS 1.2/1.3 only
- Security headers (HSTS, etc.)
- HTTP/2 enabled
- Automatic certificate renewal

### Comprehensive Tagging
- DeploymentId for unique identification
- Project, Owner, Environment tags
- Easy resource discovery
- Cost tracking per deployment

### Error Handling
- AWS credential validation
- CloudFormation template validation
- SSL certificate troubleshooting
- Deployment failure recovery
- Clear error messages and fixes

### Monitoring & Verification
- Real-time deployment progress
- CloudFormation event tracking
- SSL certificate validation
- Application health checks
- Post-deployment verification

## Supported Configurations

### Frameworks
- Reflex (Python)
- Django (Python)
- Flask (Python)
- Node.js/Express
- React/Next.js
- Custom Docker

### Databases
- PostgreSQL 15/14
- MySQL 8
- MariaDB

### OAuth Providers
- Azure AD
- Google
- GitHub
- Auth0
- None

### Instance Types
- t3.small (Dev/Test)
- t3.medium (Staging)
- t3.large (Production)
- t3.xlarge (High Traffic)

### Regions
All AWS regions supported, with quick selection for:
- us-east-1, us-east-2, us-west-1, us-west-2
- eu-west-1, eu-central-1
- ap-southeast-1

## Requirements

- AWS CLI configured with valid credentials
- Python 3.8+ (for generated scripts)
- Route53 hosted zone for your domain
- SSH key pair in AWS (for EC2 access)

## Cost Estimates

| Instance Type | Monthly Cost |
|--------------|-------------|
| t3.small     | ~$18        |
| t3.medium    | ~$33        |
| t3.large     | ~$63        |
| t3.xlarge    | ~$120       |

Includes: EC2 + EBS + Elastic IP + Route53

## Files Generated

The agent creates:

1. **CloudFormation Template** (`{project}-deployment.yaml`)
   - Complete infrastructure definition
   - Parameterized for reusability
   - UserData for automated setup

2. **Deployment Scripts**
   - `deploy-{project}.ps1` (Windows PowerShell)
   - `deploy-{project}.sh` (Linux/Mac Bash)

3. **Cleanup Scripts**
   - `destroy-{project}.ps1` (Windows)
   - `destroy-{project}.sh` (Linux/Mac)

4. **Docker Configuration**
   - `docker-compose.yml` (container orchestration)
   - `.env.example` (environment variables)

5. **Nginx Configuration**
   - `nginx.conf.template` (reverse proxy with SSL)

6. **Documentation**
   - `{project}-README.md` (deployment guide)
   - `{project}-QUICKSTART.md` (quick reference)

## Advanced Usage

### Custom Configuration

The agent can be customized by editing `agent.json`:

```json
{
  "configuration": {
    "default_region": "us-west-2",
    "instance_types": {
      "dev": "t3.small",
      "staging": "t3.medium",
      "production": "t3.large"
    }
  }
}
```

### Batch Deployments

Deploy multiple environments:

```
@cloudformation-deployer deploy dev, staging, and production environments for myapp
```

The agent will create separate deployments:
- myapp-dev (t3.small)
- myapp-staging (t3.medium)
- myapp-production (t3.large)

### Blue-Green Deployments

```
@cloudformation-deployer create a blue-green deployment for myapp
```

Agent creates:
- myapp-blue-{timestamp}
- myapp-green-{timestamp}

With DNS switching capability.

## Troubleshooting

The agent handles common issues:

| Issue | Agent Action |
|-------|-------------|
| AWS auth error | Checks credentials, suggests `aws configure` |
| Template validation error | Analyzes and suggests fixes |
| SSL certificate failed | Verifies DNS, port 80, domain accessibility |
| Deployment timeout | Checks CloudFormation events, suggests fixes |
| Resource exists | Offers to update, rename, or recreate |

## Best Practices

The agent automatically applies:

1. **Security**
   - Minimal security group ports
   - Strong TLS configuration
   - Security headers
   - IAM roles (not credentials)

2. **Reliability**
   - Health checks
   - Auto-renewal for SSL
   - CloudWatch monitoring
   - Proper error handling

3. **Cost Optimization**
   - Right-sized instances
   - Cleanup of unused resources
   - Tagging for cost tracking

4. **Maintainability**
   - Comprehensive tagging
   - Clear documentation
   - Version control ready
   - Reproducible deployments

## Integration with CI/CD

The agent can be integrated into CI/CD pipelines:

```yaml
# .github/workflows/deploy.yml
- name: Deploy to AWS
  run: |
    claude-agent cloudformation-deployer \
      --project myapp \
      --domain myapp.com \
      --region us-west-2 \
      --instance t3.medium \
      --auto-approve
```

## Comparison with Python Script

| Feature | Python Script | Claude Agent |
|---------|--------------|--------------|
| Interactive | ✅ | ✅ |
| AWS Deployment | ❌ | ✅ |
| Error Handling | Basic | Intelligent |
| Troubleshooting | Manual | Automatic |
| Verification | Manual | Automatic |
| Natural Language | ❌ | ✅ |
| Learning | ❌ | ✅ |

## Future Enhancements

Planned features:
- Multi-region deployments
- Auto-scaling configuration
- RDS database option
- Load balancer support
- S3 static asset hosting
- CloudFront CDN integration

## Support

For issues:
1. Agent will analyze and suggest fixes
2. Check CloudFormation events
3. Review generated documentation
4. Check AWS Console for details

## License

Part of the CloudFormation deployment automation system.
