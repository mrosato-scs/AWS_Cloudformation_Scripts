# CloudFormation Deployment Agent - Usage Guide

## Overview

The CloudFormation Deployment Agent is a reusable automation tool that generates complete AWS deployment configurations for web applications with HTTPS, Docker, and OAuth support.

Instead of manually creating CloudFormation templates, deployment scripts, and configurations for each new project, this agent interactively collects requirements and generates everything you need.

## What It Does

The agent automates the creation of:

1. **CloudFormation Templates** - Infrastructure as Code for AWS resources
2. **Deployment Scripts** - Interactive PowerShell and Bash deployment scripts
3. **Cleanup Scripts** - Safe resource destruction with confirmation
4. **Docker Configuration** - docker-compose.yml for your application stack
5. **Nginx Configuration** - Reverse proxy with SSL and security headers
6. **Documentation** - README and quick start guides

## Installation

### Prerequisites

- Python 3.8 or higher
- AWS CLI configured with credentials
- Git (optional, for version control)

### Setup

```bash
# Navigate to your scripts directory
cd C:\_rosato_code\_AWS_Cloudformation_Scripts

# The agent is ready to use (no dependencies required)
python cloudformation-agent.py --help
```

## Basic Usage

### Interactive Mode (Recommended)

Run the agent and answer the prompts:

```bash
python cloudformation-agent.py
```

The agent will ask you about:
- Project name
- Domain name
- AWS region
- EC2 instance type
- Database type
- Application framework
- Port configurations
- OAuth provider
- Route53 hosted zone
- Email for SSL notifications

### Example Session

```
CloudFormation Deployment Agent v1.0.0
Automated AWS deployment agent for web applications with HTTPS, Docker, and OAuth support

============================================================
CloudFormation Deployment Agent - Requirements Gathering
============================================================

What is the project name? myapp

What domain will this application use? myapp.example.com

Select AWS region
  1. us-east-1 (N. Virginia)
  2. us-east-2 (Ohio)
  3. us-west-1 (N. California)
  4. us-west-2 (Oregon)
  5. eu-west-1 (Ireland)
  6. eu-central-1 (Frankfurt)
  7. ap-southeast-1 (Singapore)
Select option (1-7) [default: 4]: 4

Select EC2 instance type
  1. t3.small (2 vCPU, 2GB RAM) - Dev/Test
  2. t3.medium (2 vCPU, 4GB RAM) - Staging
  3. t3.large (2 vCPU, 8GB RAM) - Production
  4. t3.xlarge (4 vCPU, 16GB RAM) - High Traffic
Select option (1-4) [default: 2]: 2

...

------------------------------------------------------------
Requirements Summary:
------------------------------------------------------------
  project_name: myapp
  domain_name: myapp.example.com
  aws_region: us-west-2
  instance_type: t3.medium
  ...
------------------------------------------------------------

Proceed with these settings? (yes/no): yes

============================================================
Generating CloudFormation Templates
============================================================

Creating: myapp-deployment.yaml
  ✓ Created: C:\_rosato_code\_AWS_Cloudformation_Scripts\myapp-deployment.yaml

...

============================================================
✓ Deployment Configuration Complete!
============================================================

Generated files in: C:\_rosato_code\_AWS_Cloudformation_Scripts

Next step: Run ./deploy-myapp.sh
```

## Generated Files

After running the agent, you'll have:

### 1. CloudFormation Template
**`{project}-deployment.yaml`**
- Complete infrastructure definition
- EC2 instance with UserData for automated setup
- Security groups with proper ports
- Elastic IP for static addressing
- Route53 DNS record
- IAM role for CloudWatch and SSM

### 2. Deployment Scripts
**`deploy-{project}.ps1`** (Windows PowerShell)
**`deploy-{project}.sh`** (Linux/Mac Bash)
- Interactive deployment with confirmation
- Automatic deployment ID generation
- Comprehensive tagging
- Progress tracking
- Output display

### 3. Cleanup Scripts
**`destroy-{project}.ps1`** (Windows PowerShell)
**`destroy-{project}.sh`** (Linux/Mac Bash)
- List all deployments
- Find by deployment ID or stack name
- Double confirmation required
- Resource verification

### 4. Docker Configuration
**`docker-compose.yml`**
- Database container (PostgreSQL/MySQL)
- Application container
- Volume management
- Network configuration
- Health checks

**`nginx.conf.template`**
- Reverse proxy configuration
- SSL/TLS settings
- Security headers
- WebSocket support
- HTTP/2 enabled

### 5. Documentation
**`{project}-DEPLOYMENT-README.md`**
- Comprehensive deployment guide
- Architecture overview
- Troubleshooting tips

**`{project}-QUICKSTART.md`**
- One-command deployment
- Quick reference
- Common commands

## Using Generated Files

### 1. Review Configuration

```bash
# Check the generated CloudFormation template
cat myapp-deployment.yaml

# Review parameters
cat myapp-parameters.json

# Verify docker-compose configuration
cat docker-compose.yml
```

### 2. Deploy to AWS

```bash
# Windows
.\deploy-myapp.ps1

# Linux/Mac
./deploy-myapp.sh
```

The script will:
1. Validate CloudFormation template
2. Create/update stack
3. Wait for completion (10-15 minutes)
4. Display outputs (URL, IP, deployment ID)

### 3. Access Your Application

After deployment completes:
- Application URL: `https://your-domain.com`
- SSH access: Use provided command in outputs
- Monitoring: Check logs as documented

### 4. Clean Up When Done

```bash
# List all deployments
.\destroy-myapp.ps1  # (without parameters)

# Destroy specific deployment
.\destroy-myapp.ps1 -DeploymentId myapp-20251122-120000 -Region us-west-2

# Or by stack name
.\destroy-myapp.ps1 -StackName myapp-stack-20251122 -Region us-west-2
```

## Advanced Usage

### Custom Output Directory

```bash
python cloudformation-agent.py --output-dir /path/to/output
```

### Custom Configuration

You can modify `cloudformation-deployment-agent.json` to:
- Add new prompt options
- Change default values
- Add new phases to the workflow
- Customize tagging strategy

Example: Add a new region

```json
{
  "options": [
    ...existing regions...,
    {"label": "ap-northeast-1 (Tokyo)", "value": "ap-northeast-1"}
  ]
}
```

### Framework-Specific Customization

The agent supports multiple frameworks:
- **Reflex** (Python) - Full support with frontend/backend
- **Django** (Python) - WSGI configuration
- **Flask** (Python) - Lightweight setup
- **Node.js/Express** - npm/yarn support
- **React/Next.js** - Static + API routes
- **Custom Docker** - Bring your own Dockerfile

## Architecture Patterns

### Single Container Application

Set `backend_port` to 0 for applications without separate backend:

```
Frontend application port: 3000
Backend API port (0 for none): 0
```

### Multi-Container Application

Specify both frontend and backend ports:

```
Frontend application port: 3000
Backend API port (0 for none): 8000
```

### Multiple Environments

Run the agent multiple times for different environments:

```bash
# Development
python cloudformation-agent.py
# Use: dev.myapp.com, t3.small

# Staging
python cloudformation-agent.py
# Use: staging.myapp.com, t3.medium

# Production
python cloudformation-agent.py
# Use: myapp.com, t3.large
```

## Tagging Strategy

All resources are tagged with:

- **DeploymentId**: `{project}-{timestamp}` (unique identifier)
- **Domain**: Your application domain
- **StackName**: CloudFormation stack name
- **Project**: Project name
- **Owner**: Your username
- **Environment**: Environment type
- **Framework**: Application framework
- **ManagedBy**: CloudFormation

This makes it easy to:
- Find all resources for a deployment
- Track costs per deployment
- Clean up specific deployments
- Organize resources by project

Example AWS CLI query:

```bash
# Find all resources for a deployment
aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=DeploymentId,Values=myapp-20251122-120000 \
    --region us-west-2

# Find all resources for a project
aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=Project,Values=myapp \
    --region us-west-2
```

## Adapting for New Projects

### Scenario 1: New Python Web App

```bash
python cloudformation-agent.py

Project name: analytics-dashboard
Domain: analytics.company.com
Framework: Django
Database: PostgreSQL 15
Instance: t3.medium
OAuth: Auth0
```

### Scenario 2: React + Node.js API

```bash
python cloudformation-agent.py

Project name: react-app
Domain: app.company.com
Framework: nextjs
Database: PostgreSQL 15
Frontend port: 3000
Backend port: 4000
OAuth: Google
```

### Scenario 3: Internal Tool (No OAuth)

```bash
python cloudformation-agent.py

Project name: admin-tool
Domain: admin.internal.company.com
Framework: Flask
Database: PostgreSQL 15
OAuth: None
```

## Troubleshooting

### Agent Errors

**"Configuration file not found"**
```bash
# Ensure you're in the correct directory
cd C:\_rosato_code\_AWS_Cloudformation_Scripts
python cloudformation-agent.py
```

**"Template file not found"**
```bash
# Ensure base templates exist in the same directory
ls scs-time-management-deployment.yaml
ls deploy-scs-time-management.ps1
```

### Deployment Errors

**CloudFormation validation failed**
- Check AWS CLI credentials
- Verify region is correct
- Review generated template

**Stack creation failed**
- Check CloudFormation events in AWS Console
- Verify Route53 hosted zone ID
- Ensure SSH key pair exists in region

**SSL certificate failed**
- Verify DNS points to EC2 instance
- Check port 80 is open in security group
- Wait 60 seconds for DNS propagation

## Best Practices

1. **Version Control**: Commit generated files to Git
2. **Test First**: Deploy to dev environment first
3. **Review Templates**: Always review generated CloudFormation before deploying
4. **Backup Parameters**: Keep parameters file secure (contains credentials)
5. **Tag Everything**: Use consistent tagging across all deployments
6. **Document Changes**: Update documentation if you customize templates
7. **Clean Up**: Destroy test deployments promptly to save costs

## Security Considerations

1. **Credentials**: Never commit `.env` files or parameters with secrets
2. **SSH Keys**: Protect PEM files with proper permissions (chmod 400)
3. **SSL Certificates**: Auto-renewal is configured, but monitor expiry
4. **Security Groups**: Only open required ports
5. **IAM Roles**: Use minimal permissions principle
6. **OAuth**: Store client secrets in environment variables

## Cost Management

Estimated monthly costs per deployment:

| Instance Type | EBS | Elastic IP | Route53 | Total/Month |
|--------------|-----|------------|---------|-------------|
| t3.small     | $3  | Free*      | $0.50   | ~$18        |
| t3.medium    | $3  | Free*      | $0.50   | ~$33        |
| t3.large     | $3  | Free*      | $0.50   | ~$63        |

*Elastic IP is free when attached to running instance

To minimize costs:
- Use t3.small for dev/test
- Destroy unused deployments
- Schedule instance stop/start
- Use AWS Budgets for alerts

## Support and Contributions

### Getting Help

1. Check `DEPLOYMENT-STEPS-GUIDE.md` for detailed manual steps
2. Review generated README files
3. Check CloudFormation events for deployment issues
4. Review logs: `/var/log/user-data.log` on EC2

### Customizing the Agent

The agent is designed to be extended:

1. **Add new prompts** in `cloudformation-deployment-agent.json`
2. **Create new phases** in the workflow
3. **Add custom templates** for specific frameworks
4. **Extend validation** in `cloudformation-agent.py`

### Example: Adding a New Database Option

Edit `cloudformation-deployment-agent.json`:

```json
{
  "id": "database_type",
  "options": [
    ...existing options...,
    {"label": "MongoDB", "value": "mongo:latest"}
  ]
}
```

## Quick Reference

### Agent Commands

```bash
# Run agent
python cloudformation-agent.py

# Custom output directory
python cloudformation-agent.py --output-dir ./my-project

# Custom config
python cloudformation-agent.py --config my-config.json
```

### Deployment Commands

```bash
# Deploy (Windows)
.\deploy-{project}.ps1

# Deploy (Linux/Mac)
./deploy-{project}.sh

# Destroy (Windows)
.\destroy-{project}.ps1 -DeploymentId {id} -Region {region}

# Destroy (Linux/Mac)
./destroy-{project}.sh -d {id} -r {region}
```

### AWS Commands

```bash
# Check stack status
aws cloudformation describe-stacks --stack-name {stack} --region {region}

# View stack events
aws cloudformation describe-stack-events --stack-name {stack} --region {region}

# Find resources by tag
aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=DeploymentId,Values={id} \
    --region {region}
```

## Conclusion

The CloudFormation Deployment Agent provides a repeatable, automated way to deploy web applications to AWS with production-ready security, monitoring, and management.

By answering a few questions, you get:
- Complete infrastructure as code
- Automated deployment scripts
- SSL/HTTPS configuration
- Docker orchestration
- Comprehensive documentation

This saves 2-3 hours per deployment and ensures consistent, secure deployments across all your projects.
