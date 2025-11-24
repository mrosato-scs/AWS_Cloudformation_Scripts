# AWS CloudFormation Deployment Automation

Complete automation system for deploying web applications to AWS with HTTPS, Docker, Nginx, and OAuth support.

## 🚀 Quick Start

### Option 1: Claude Agent (Easiest)

Use the autonomous Claude agent for fully automated deployment:

```
@cloudformation-deployer deploy my application
```

The agent will:
- Interactively gather requirements
- Generate all configuration files
- Deploy to AWS automatically
- Verify SSL and application health
- Provide complete status updates

**See**: [.claude/agents/cloudformation-deployer/README.md](.claude/agents/cloudformation-deployer/README.md)

### Option 2: Python Agent (For Scripts)

Use the deployment agent to generate everything you need:

```bash
python cloudformation-agent.py
```

Answer the prompts and get:
- CloudFormation template
- Deployment scripts (PowerShell + Bash)
- Cleanup scripts
- Docker configuration
- Nginx configuration
- Complete documentation

Then deploy:

```bash
# Windows
.\deploy-{your-project}.ps1

# Linux/Mac
./deploy-{your-project}.sh
```

### Option 3: Existing SCS Scripts

For the SCS Time Management application:

```bash
# Windows
.\deploy-scs-time-management.ps1

# Linux/Mac
./deploy-scs-time-management-interactive.sh
```

## 📚 Documentation

### 🌟 Start Here
| Document | Purpose |
|----------|---------|
| **[COMPLETE-SOLUTION.md](COMPLETE-SOLUTION.md)** | ⭐ Complete guide with all 3 automation options |
| **[README.md](README.md)** | This file - Quick start guide |

### Agent Documentation
| Document | Purpose |
|----------|---------|
| **[.claude/agents/cloudformation-deployer/README.md](.claude/agents/cloudformation-deployer/README.md)** | Claude Agent guide (autonomous) |
| **[AGENT-USAGE-GUIDE.md](AGENT-USAGE-GUIDE.md)** | Python agent guide (semi-automated) |

### System Documentation
| Document | Purpose |
|----------|---------|
| **[AUTOMATION-SUMMARY.md](AUTOMATION-SUMMARY.md)** | System architecture and overview |
| **[DEPLOYMENT-STEPS-GUIDE.md](DEPLOYMENT-STEPS-GUIDE.md)** | Manual deployment process reference |

### SCS Time Management
| Document | Purpose |
|----------|---------|
| **[QUICKSTART.md](QUICKSTART.md)** | Quick reference for SCS deployment |
| **[SCS-DEPLOYMENT-README.md](SCS-DEPLOYMENT-README.md)** | Detailed SCS deployment guide |

## 🎯 What You Get

### Automated Infrastructure
- ✅ EC2 instance (Amazon Linux 2)
- ✅ Security groups (ports 22, 80, 443)
- ✅ Elastic IP (static addressing)
- ✅ Route53 DNS record
- ✅ IAM roles (CloudWatch, SSM)

### Automated Software Setup
- ✅ Docker and Docker Compose
- ✅ Nginx reverse proxy
- ✅ Let's Encrypt SSL certificate
- ✅ Automatic certificate renewal
- ✅ Application deployment

### Security Features
- ✅ HTTPS with TLS 1.2/1.3
- ✅ Security headers (HSTS, etc.)
- ✅ HTTP/2 enabled
- ✅ Strong cipher suites
- ✅ HTTP to HTTPS redirect

### Management Features
- ✅ Comprehensive tagging
- ✅ Easy resource discovery
- ✅ Safe cleanup scripts
- ✅ CloudWatch monitoring
- ✅ SSM access

## ⏱️ Time Savings

| Task | Manual | Automated | Savings |
|------|--------|-----------|---------|
| Deployment | 2-3 hours | 15 minutes | ~2-3 hours |
| Cleanup | 30-60 minutes | 5 minutes | ~25-55 minutes |

## 🛠️ Tools Included

### 1. Claude Agent (Autonomous)
**Location**: `.claude/agents/cloudformation-deployer/`

Autonomous agent that handles the entire deployment process:
- Gathers requirements interactively
- Generates all configuration files
- Deploys to AWS and monitors progress
- Verifies SSL certificates and health
- Handles errors intelligently
- Lists and manages deployments
- Safe cleanup with verification

**Usage**: `@cloudformation-deployer deploy my application`

### 2. Python Deployment Agent
**File**: `cloudformation-agent.py`

Script-based agent that generates deployment configurations.

**Supports**:
- Reflex, Django, Flask (Python)
- Node.js, Express, Next.js (JavaScript)
- PostgreSQL, MySQL, MariaDB (Databases)
- Azure AD, Google, GitHub, Auth0 (OAuth)

**Usage**: `python cloudformation-agent.py`

### 3. CloudFormation Templates
**File**: `scs-time-management-deployment.yaml`

Infrastructure as Code template for AWS resources.

### 4. Deployment Scripts
**Files**:
- `deploy-scs-time-management.ps1` (Windows)
- `deploy-scs-time-management-interactive.sh` (Linux/Mac)

Interactive scripts with region and domain prompts.

### 5. Cleanup Scripts
**Files**:
- `destroy-scs-deployment.ps1` (Windows)
- `destroy-scs-deployment.sh` (Linux/Mac)

Safe resource destruction with double confirmation.

## 📋 Requirements

- AWS CLI configured with credentials
- Python 3.8+ (for deployment agent)
- Route53 hosted zone for your domain
- SSH key pair in AWS

## 🏗️ Architecture

```
Internet
   │
   ▼
Route53 DNS ──► Elastic IP ──► EC2 Instance
                                   │
                                   ├─ Nginx (reverse proxy)
                                   │   └─ SSL/TLS termination
                                   │
                                   ├─ Docker
                                   │   ├─ Web container (app)
                                   │   └─ Database container
                                   │
                                   └─ Security Group
                                       ├─ Port 22 (SSH)
                                       ├─ Port 80 (HTTP → HTTPS)
                                       └─ Port 443 (HTTPS)
```

## 🔖 Tagging Strategy

All resources are tagged for easy management:

```yaml
DeploymentId: {project}-{timestamp}
Domain: {domain-name}
Project: {project-name}
Owner: {username}
Environment: {dev/staging/production}
Framework: {reflex/django/nodejs/etc}
ManagedBy: CloudFormation
```

Find resources by tag:

```bash
aws resourcegroupstaggingapi get-resources \
    --tag-filters Key=DeploymentId,Values=myapp-20251122-120000
```

## 💰 Cost Estimate

Monthly cost per deployment:

| Instance Type | Estimated Cost |
|--------------|----------------|
| t3.small     | ~$18/month     |
| t3.medium    | ~$33/month     |
| t3.large     | ~$63/month     |

Includes: EC2 + EBS + Elastic IP + Route53

## 🎓 Example Workflows

### Deploy a Django Application

```bash
$ python cloudformation-agent.py

Project name: company-portal
Domain: portal.company.com
Region: us-west-2
Instance: t3.large
Database: PostgreSQL 15
Framework: Django
OAuth: Google

# Generates all files
# Then deploy:
$ ./deploy-company-portal.sh
```

### Deploy Multiple Environments

```bash
# Dev
python cloudformation-agent.py
# dev.myapp.com, t3.small

# Staging
python cloudformation-agent.py
# staging.myapp.com, t3.medium

# Production
python cloudformation-agent.py
# myapp.com, t3.large
```

### Clean Up a Deployment

```bash
# List all deployments
.\destroy-scs-deployment.ps1

# Destroy specific deployment
.\destroy-scs-deployment.ps1 -DeploymentId myapp-20251122-120000 -Region us-west-2
```

## 🔍 Troubleshooting

### Check Deployment Status

```bash
aws cloudformation describe-stacks --stack-name {stack-name} --region {region}
```

### View Deployment Logs

```bash
ssh -i your-key.pem ec2-user@{public-ip} 'tail -f /var/log/user-data.log'
```

### Check Application Logs

```bash
ssh -i your-key.pem ec2-user@{public-ip} 'docker logs -f web'
```

### Common Issues

| Issue | Solution |
|-------|----------|
| SSL certificate failed | Verify DNS points to EC2, port 80 open |
| Stack creation failed | Check CloudFormation events |
| Application not starting | Check Docker logs |
| OAuth redirect error | Update .env and recreate containers |

## 📁 File Structure

```
.
├── cloudformation-agent.py                    # Deployment agent
├── cloudformation-deployment-agent.json       # Agent configuration
│
├── scs-time-management-deployment.yaml        # CloudFormation template
├── scs-time-management-parameters.json        # Parameters
│
├── deploy-scs-time-management.ps1             # Windows deploy
├── deploy-scs-time-management-interactive.sh  # Linux deploy
├── destroy-scs-deployment.ps1                 # Windows cleanup
├── destroy-scs-deployment.sh                  # Linux cleanup
│
├── AGENT-USAGE-GUIDE.md                       # Agent guide
├── AUTOMATION-SUMMARY.md                      # Complete overview
├── DEPLOYMENT-STEPS-GUIDE.md                  # Manual process
├── QUICKSTART.md                              # Quick reference
├── SCS-DEPLOYMENT-README.md                   # Detailed guide
└── README.md                                  # This file
```

## 🚦 Getting Started

1. **Read the documentation**:
   - Start with [AUTOMATION-SUMMARY.md](AUTOMATION-SUMMARY.md) for overview
   - Read [AGENT-USAGE-GUIDE.md](AGENT-USAGE-GUIDE.md) for usage

2. **Run the agent**:
   ```bash
   python cloudformation-agent.py
   ```

3. **Deploy**:
   ```bash
   ./deploy-{your-project}.sh
   ```

4. **Access your application**:
   ```
   https://your-domain.com
   ```

## 🎯 Use Cases

- **Development**: Quick dev environments
- **Staging**: Pre-production testing
- **Production**: Production deployments
- **Multi-tenant**: Separate deployments per tenant
- **Blue-Green**: Zero-downtime deployments

## 🔐 Security Best Practices

1. Never commit `.env` files or credentials
2. Protect SSH keys (chmod 400)
3. Use strong passwords for databases
4. Monitor SSL certificate expiry
5. Keep security groups minimal
6. Use IAM roles instead of credentials
7. Enable CloudWatch logging

## 📞 Support

For issues or questions:
1. Check the troubleshooting section
2. Review CloudFormation events
3. Check logs: `/var/log/user-data.log`
4. Review Docker logs: `docker logs <container>`

## 📝 License

This automation system is provided as-is for deploying web applications to AWS.

## 🎉 Success Story

**SCS Time Management** deployed successfully:
- Domain: time.staging.strategicclaims.global
- SSL: Valid Let's Encrypt certificate
- Auto-renewal: Configured
- OAuth: Azure AD working
- Status: Production ready
- Time: 15 minutes from start to finish

---

**Ready to deploy your next project?**

```bash
python cloudformation-agent.py
```
