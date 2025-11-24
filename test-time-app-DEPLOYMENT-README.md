# TEST-TIME-APP - Deployment Guide

## Overview

Automated deployment for test-time-app using AWS CloudFormation, Docker, Nginx, and Let's Encrypt SSL.

- **Domain**: dashboard.staging.strategicclaims.global
- **Framework**: reflex
- **Database**: postgres:15-alpine
- **Deployment ID**: test-time-app-20251122-163752

## Quick Start

### Deploy

```bash
# Windows
.\deploy-test-time-app.ps1

# Linux/Mac
./deploy-test-time-app.sh
```

### Destroy

```bash
# Windows
.\destroy-test-time-app.ps1 -DeploymentId test-time-app-20251122-163752

# Linux/Mac
./destroy-test-time-app.sh -d test-time-app-20251122-163752
```

## Architecture

- **EC2 Instance**: t3.small
- **Database**: PostgreSQL in Docker container
- **Reverse Proxy**: Nginx with HTTP/2
- **SSL**: Let's Encrypt with auto-renewal
- **DNS**: Route53 A record

## Generated Files

- `test-time-app-deployment.yaml` - CloudFormation template
- `test-time-app-parameters.json` - Deployment parameters
- `deploy-test-time-app.ps1` - Windows deployment script
- `deploy-test-time-app.sh` - Linux/Mac deployment script
- `destroy-test-time-app.ps1` - Windows cleanup script
- `destroy-test-time-app.sh` - Linux/Mac cleanup script
- `docker-compose.yml` - Container orchestration
- `nginx.conf.template` - Nginx configuration

## Next Steps

1. Review generated CloudFormation template
2. Update parameters file with your credentials
3. Run deployment script
4. Access application at: https://dashboard.staging.strategicclaims.global

## Support

For issues, check:
- CloudFormation events in AWS Console
- `/var/log/user-data.log` on EC2 instance
- Docker container logs: `docker logs <container>`
