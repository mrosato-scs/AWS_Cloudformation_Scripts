# TEST-TIME-APP - Quick Start

## One-Command Deployment

```bash
./deploy-test-time-app.sh
```

The script will:
1. Validate CloudFormation template
2. Create EC2 instance with Docker
3. Install Nginx reverse proxy
4. Obtain SSL certificate from Let's Encrypt
5. Configure DNS in Route53
6. Deploy application containers

## What You Need

- AWS CLI configured with credentials
- Route53 hosted zone for your domain
- SSH key pair for EC2 access

## Deployment Time

Approximately 10-15 minutes for complete deployment.

## After Deployment

Your application will be available at:
**https://dashboard.staging.strategicclaims.global**

## Monitoring

```bash
# View deployment logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'tail -f /var/log/user-data.log'

# View application logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'docker logs -f web'
```

## Cleanup

```bash
./destroy-test-time-app.sh -d test-time-app-20251122-163752
```
