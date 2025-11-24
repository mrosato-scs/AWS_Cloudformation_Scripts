# Complete Deployment Steps Guide
## From Zero to Production HTTPS Deployment

This document captures the complete step-by-step process for deploying a web application to AWS EC2 with full HTTPS, SSL certificates, and proper security.

---

## Phase 1: Manual EC2 Setup (What We Did)

### Step 1: Launch EC2 Instance
```bash
# Create EC2 instance via AWS Console or CLI
aws ec2 run-instances \
    --image-id ami-0d5eff06f840b45e9 \
    --instance-type t3.medium \
    --key-name your-key-pair \
    --security-group-ids sg-xxxxx \
    --region us-west-2
```

**Security Group Ports Required:**
- 22 (SSH)
- 80 (HTTP - for Let's Encrypt and redirect)
- 443 (HTTPS)
- 3000, 8000 (Optional - direct app access)

### Step 2: Install Docker
```bash
# SSH to instance
ssh -i your-key.pem ec2-user@<PUBLIC_IP>

# Install Docker (Amazon Linux 2)
sudo yum update -y
sudo amazon-linux-extras install -y docker
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" \
    -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

### Step 3: Deploy Application with Docker
```bash
# Create application directory
mkdir -p /opt/app
cd /opt/app

# Create .env file with configuration
cat > .env << 'EOF'
POSTGRES_USER=admin
POSTGRES_PASSWORD=secure_password
POSTGRES_DB=mydb
AZURE_AD_REDIRECT_URI=https://yourdomain.com/oauth/callback
# ... other environment variables
EOF

# Create docker-compose.yml
cat > docker-compose.yml << 'EOF'
version: '3.8'
services:
  db:
    image: postgres:15-alpine
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - app_network

  web:
    build: .
    ports:
      - "3000:3000"
      - "8000:8000"
    env_file:
      - .env
    depends_on:
      - db
    networks:
      - app_network

volumes:
  postgres_data:

networks:
  app_network:
EOF

# Start containers
sudo docker-compose up -d --build
```

### Step 4: Install Nginx Reverse Proxy
```bash
# Install Nginx (Amazon Linux 2)
sudo amazon-linux-extras install -y nginx1
sudo systemctl start nginx
sudo systemctl enable nginx

# Create initial HTTP config
sudo cat > /etc/nginx/conf.d/app.conf << 'EOF'
server {
    listen 80;
    server_name yourdomain.com;

    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 86400;
    }

    location /_event {
        proxy_pass http://localhost:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_read_timeout 86400;
    }
}
EOF

# Test and reload
sudo nginx -t
sudo systemctl reload nginx
```

### Step 5: Configure DNS
```bash
# Update Route53 A record to point to EC2 public IP
aws route53 change-resource-record-sets \
    --hosted-zone-id Z0123456789ABC \
    --change-batch '{
        "Changes": [{
            "Action": "UPSERT",
            "ResourceRecordSet": {
                "Name": "yourdomain.com",
                "Type": "A",
                "TTL": 300,
                "ResourceRecords": [{"Value": "1.2.3.4"}]
            }
        }]
    }'

# Wait for DNS propagation (30-60 seconds)
nslookup yourdomain.com 8.8.8.8
```

### Step 6: Install SSL Certificate (Let's Encrypt)
```bash
# Install acme.sh
curl https://get.acme.sh | sh -s email=admin@yourdomain.com
source ~/.bashrc

# Create webroot directory
sudo mkdir -p /var/www/certbot

# Obtain certificate
sudo ~/.acme.sh/acme.sh --issue \
    -d yourdomain.com \
    -w /var/www/certbot \
    --server letsencrypt

# Install certificate to Nginx
sudo mkdir -p /etc/nginx/ssl
sudo ~/.acme.sh/acme.sh --install-cert -d yourdomain.com --ecc \
    --key-file /etc/nginx/ssl/yourdomain.com.key \
    --fullchain-file /etc/nginx/ssl/yourdomain.com.crt \
    --reloadcmd 'systemctl reload nginx'
```

### Step 7: Configure Nginx for HTTPS
```bash
# Update Nginx config with SSL
sudo cat > /etc/nginx/conf.d/app.conf << 'EOF'
# HTTP - Redirect to HTTPS
server {
    listen 80;
    server_name yourdomain.com;

    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        return 301 https://$server_name$request_uri;
    }
}

# HTTPS - Main application
server {
    listen 443 ssl;
    http2 on;
    server_name yourdomain.com;

    ssl_certificate /etc/nginx/ssl/yourdomain.com.crt;
    ssl_certificate_key /etc/nginx/ssl/yourdomain.com.key;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers 'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256';
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # Security headers
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 86400;
    }

    location /_event {
        proxy_pass http://localhost:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_read_timeout 86400;
    }
}
EOF

# Test and reload
sudo nginx -t
sudo systemctl reload nginx
```

### Step 8: Update Application Configuration
```bash
# Update .env with HTTPS redirect URI
cd /opt/app
sudo sed -i 's|http://.*callback|https://yourdomain.com/oauth/callback|g' .env

# Recreate containers with new config
sudo docker-compose down
sudo docker-compose up -d
```

### Step 9: Verify Certificate Auto-Renewal
```bash
# Check cron job (added automatically by acme.sh)
crontab -l | grep acme

# Test renewal (dry run)
sudo ~/.acme.sh/acme.sh --renew -d yourdomain.com --force --dry-run
```

### Step 10: Update Azure AD/OAuth Configuration
1. Go to Azure Portal → App Registrations
2. Find your application
3. Navigate to Authentication
4. Add redirect URI: `https://yourdomain.com/oauth/callback`
5. Save changes

---

## Phase 2: CloudFormation Automation (What We Built)

### Architecture Overview

```
CloudFormation Stack
├── EC2 Instance
│   ├── UserData Script (automated setup)
│   ├── Docker installation
│   ├── Docker Compose installation
│   ├── Nginx installation
│   ├── acme.sh installation
│   └── Application deployment
├── Security Group
│   ├── Port 22 (SSH)
│   ├── Port 80 (HTTP)
│   └── Port 443 (HTTPS)
├── Elastic IP (static IP)
├── Route53 DNS Record (A record)
└── IAM Role (CloudWatch, SSM)
```

### Key Components Created

1. **CloudFormation Template** (`scs-time-management-deployment.yaml`)
   - Infrastructure as Code
   - All resources defined
   - UserData for automated setup

2. **Interactive Deployment Scripts**
   - PowerShell: `deploy-scs-time-management.ps1`
   - Bash: `deploy-scs-time-management-interactive.sh`
   - Prompts for region and domain
   - Auto-generates deployment ID
   - Tags all resources

3. **Cleanup Scripts**
   - PowerShell: `destroy-scs-deployment.ps1`
   - Bash: `destroy-scs-deployment.sh`
   - Lists all deployments
   - Safe deletion with confirmation
   - Finds by deployment ID or stack name

4. **Comprehensive Tagging**
   - DeploymentId: Unique timestamp
   - Domain: Application domain
   - StackName: Stack identifier
   - Project, Owner, ManagedBy

---

## Phase 3: Applying to New Projects

### Quick Adaptation Checklist

1. **Update Application-Specific Values**
   ```yaml
   # In CloudFormation template, update:
   - Application name
   - Default ports
   - Docker image/build context
   - Environment variables
   ```

2. **Customize docker-compose.yml**
   ```yaml
   # Modify services for your stack:
   - Database type (Postgres, MySQL, MongoDB, etc.)
   - Application framework (Reflex, Django, Node.js, etc.)
   - Additional services (Redis, RabbitMQ, etc.)
   ```

3. **Update Nginx Configuration**
   ```nginx
   # Adjust proxy settings:
   - Backend ports
   - WebSocket paths
   - API endpoints
   - Static file serving
   ```

4. **Modify Parameters**
   ```json
   # In parameters file:
   - Azure AD → Your OAuth provider
   - SMTP settings
   - Database credentials
   - API keys
   ```

### Generic Template Structure

```yaml
# Reusable pattern for any web application:

Parameters:
  - AppName
  - DomainName
  - Region
  - InstanceType
  - DatabaseType
  - OAuthProvider
  - ... other app-specific params

Resources:
  - EC2Instance (with UserData)
  - SecurityGroup
  - ElasticIP
  - Route53Record
  - IAM Role

UserData:
  1. Install Docker
  2. Install Nginx
  3. Clone/download application
  4. Configure .env
  5. Start containers
  6. Install SSL certificate
  7. Configure Nginx for HTTPS

Outputs:
  - ApplicationURL
  - PublicIP
  - DeploymentId
```

---

## Phase 4: Common Patterns & Best Practices

### Pattern 1: Multi-Container Applications

```yaml
services:
  frontend:
    build: ./frontend
    ports: ["3000:3000"]

  backend:
    build: ./backend
    ports: ["8000:8000"]

  database:
    image: postgres:15

  cache:
    image: redis:alpine

  queue:
    image: rabbitmq:management
```

### Pattern 2: Multiple Domains/Subdomains

```nginx
# app.conf
server {
    listen 443 ssl;
    server_name app.yourdomain.com;
    # main application
}

server {
    listen 443 ssl;
    server_name api.yourdomain.com;
    # API backend
}

server {
    listen 443 ssl;
    server_name admin.yourdomain.com;
    # admin panel
}
```

### Pattern 3: Blue-Green Deployments

```bash
# Tag deployments for easy switching
DeploymentId: app-blue-20251122
DeploymentId: app-green-20251122

# Update DNS to switch between them
aws route53 change-resource-record-sets ...
```

### Pattern 4: Environment-Specific Deployments

```bash
# Development
./deploy-scs-time-management.ps1
# Use: dev.yourdomain.com
# Instance: t3.small
# Tags: Environment=Development

# Staging
./deploy-scs-time-management.ps1
# Use: staging.yourdomain.com
# Instance: t3.medium
# Tags: Environment=Staging

# Production
./deploy-scs-time-management.ps1
# Use: yourdomain.com
# Instance: t3.large
# Tags: Environment=Production
```

---

## Phase 5: Troubleshooting Checklist

### Issue: SSL Certificate Failed

```bash
# Check DNS
nslookup yourdomain.com 8.8.8.8

# Check port 80 accessible
curl -I http://yourdomain.com/.well-known/acme-challenge/test

# Manual certificate request
sudo ~/.acme.sh/acme.sh --issue -d yourdomain.com -w /var/www/certbot --debug
```

### Issue: Application Not Starting

```bash
# Check Docker logs
docker logs <container_name>

# Check environment variables
docker exec <container> env

# Recreate containers
docker-compose down
docker-compose up -d --build
```

### Issue: Nginx Not Proxying

```bash
# Test config
nginx -t

# Check Nginx logs
tail -f /var/log/nginx/error.log

# Verify upstream is running
curl http://localhost:3000
```

### Issue: OAuth Redirect Mismatch

```bash
# Check environment variable
grep REDIRECT_URI .env

# Verify container has it
docker exec <container> env | grep REDIRECT

# Recreate container if needed
docker-compose down && docker-compose up -d
```

---

## Phase 6: Monitoring & Maintenance

### Log Locations

```bash
# System logs
/var/log/user-data.log         # CloudFormation UserData
/var/log/cloud-init.log         # Cloud-init logs

# Application logs
docker logs <container>         # Container logs
/opt/app/logs/                 # Application logs (if configured)

# Nginx logs
/var/log/nginx/access.log      # Access logs
/var/log/nginx/error.log       # Error logs

# SSL logs
/root/.acme.sh/acme.sh.log     # Certificate operations
```

### Monitoring Commands

```bash
# Check service status
systemctl status docker
systemctl status nginx

# Check container status
docker ps -a

# Check disk space
df -h

# Check memory
free -m

# Check certificate expiry
sudo ~/.acme.sh/acme.sh --list
```

### Backup Strategy

```bash
# Database backup
docker exec <db_container> pg_dump -U user dbname > backup.sql

# Volume backup
docker run --rm \
    -v <volume_name>:/data \
    -v $(pwd):/backup \
    alpine tar czf /backup/data.tar.gz /data

# Configuration backup
tar czf config-backup.tar.gz .env docker-compose.yml /etc/nginx/conf.d/
```

---

## Summary: Time Savings

**Manual Setup**: 2-3 hours per deployment
**CloudFormation**: 15 minutes per deployment

**Manual cleanup**: 30-60 minutes
**Automated cleanup**: 5 minutes

**Total time saved per project**: ~2-3 hours

This guide serves as a template for any future web application deployment to AWS with HTTPS.
