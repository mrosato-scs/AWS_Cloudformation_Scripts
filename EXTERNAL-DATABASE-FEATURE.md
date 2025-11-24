# External Database Support - Feature Documentation

## Overview

The CloudFormation Deployment Agent now supports both **containerized** and **external** database deployments, giving you flexibility in how you manage your application's database.

## New Features

### 1. Database Deployment Options

When running the agent, you'll now be prompted to choose:

1. **Containerized (Docker)** - Recommended for dev/test
   - Database runs as a Docker container alongside your application
   - Data persists in Docker volumes on the EC2 instance
   - Automatic health checks and startup ordering
   - No additional infrastructure needed

2. **External PostgreSQL** - Use existing PostgreSQL database
   - Connect to an existing PostgreSQL server (on-premises, cloud, RDS, etc.)
   - Provide connection details (host, port, database name, credentials)
   - Application uses external database URL
   - No database container created

3. **External MySQL** - Use existing MySQL database
   - Connect to an existing MySQL server
   - Same external connection approach as PostgreSQL
   - No database container created

### 2. Project Directory Creation

All generated files are now automatically organized in a project-specific directory:

```
{project-name}-deployment/
├── {project}-deployment.yaml
├── {project}-parameters.json
├── deploy-{project}.ps1
├── deploy-{project}.sh
├── destroy-{project}.ps1
├── destroy-{project}.sh
├── docker-compose.yml
├── nginx.conf.template
├── .env.example
├── {project}-DEPLOYMENT-README.md
└── {project}-QUICKSTART.md
```

**Benefits**:
- Clean organization
- Easy to find all project files
- No clutter in the scripts directory
- Ready to version control

## How It Works

### Containerized Database (Default)

**docker-compose.yml includes**:
```yaml
services:
  db:
    image: postgres:15-alpine
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $POSTGRES_USER"]

  web:
    depends_on:
      db:
        condition: service_healthy
```

**.env.example includes**:
```bash
POSTGRES_USER=app_user
POSTGRES_PASSWORD=change_me_in_production
POSTGRES_DB=app_database
POSTGRES_URL=postgresql://app_user:change_me_in_production@db:5432/app_database
```

### External Database

**docker-compose.yml includes**:
```yaml
services:
  web:
    env_file:
      - .env
    # NO db service
    # NO depends_on database
```

**.env.example includes**:
```bash
DATABASE_HOST=db.example.com
DATABASE_PORT=5432
DATABASE_NAME=myapp
DATABASE_USERNAME=dbuser
DATABASE_PASSWORD=CHANGE_THIS_PASSWORD
POSTGRES_URL=postgresql://dbuser:CHANGE_THIS_PASSWORD@db.example.com:5432/myapp
```

## Usage Example

### Running the Agent

```bash
$ python cloudformation-agent.py

CloudFormation Deployment Agent - Requirements Gathering
============================================================

What is the project name?: my-app

What domain will this application use?: app.company.com

...

How should the database be deployed?
  1. Containerized (Docker) - Recommended for dev/test
  2. External PostgreSQL - Use existing database
  3. External MySQL - Use existing database
Select option (1-3) [default: 1]: 2

External database host/endpoint: db.production.company.com
External database port [default: 5432]: 5432
External database name: myapp_production
External database username: myapp_user
External database password: ********

...

📁 Created project directory: my-app-deployment

✓ Deployment Configuration Complete!

Generated files in: my-app-deployment

Next steps:
1. cd my-app-deployment
2. Review the generated files
3. Run: ./deploy-my-app.sh
```

### Generated Files

The agent creates a project directory with all necessary files:

```bash
$ cd my-app-deployment
$ ls -la

-rw-r--r--  my-app-deployment.yaml
-rw-r--r--  my-app-parameters.json
-rwxr-xr-x  deploy-my-app.ps1
-rwxr-xr-x  deploy-my-app.sh
-rwxr-xr-x  destroy-my-app.ps1
-rwxr-xr-x  destroy-my-app.sh
-rw-r--r--  docker-compose.yml        # No db service!
-rw-r--r--  nginx.conf.template
-rw-r--r--  .env.example              # External DB config
-rw-r--r--  my-app-DEPLOYMENT-README.md
-rw-r--r--  my-app-QUICKSTART.md
```

## Configuration Files

### docker-compose.yml (External DB)

Notice the absence of the `db` service and `depends_on`:

```yaml
version: '3.8'

services:
  web:
    build: .
    ports:
      - "3000:3000"
      - "8000:8000"
    env_file:
      - .env
    networks:
      - app_network
    volumes:
      - app_state:/app/.states
      - app_web:/app/.web

volumes:
  app_state:
  app_web:

networks:
  app_network:
    driver: bridge
```

### .env.example (External DB)

```bash
# Application Configuration
APP_NAME=my-app
DOMAIN_NAME=app.company.com

# External Database Configuration
DATABASE_HOST=db.production.company.com
DATABASE_PORT=5432
DATABASE_NAME=myapp_production
DATABASE_USERNAME=myapp_user
DATABASE_PASSWORD=CHANGE_THIS_PASSWORD
POSTGRES_URL=postgresql://myapp_user:CHANGE_THIS_PASSWORD@db.production.company.com:5432/myapp_production

# OAuth Configuration (AZURE_AD)
AZURE_AD_CLIENT_ID=your_client_id
AZURE_AD_CLIENT_SECRET=your_client_secret
AZURE_AD_TENANT_ID=your_tenant_id
AZURE_AD_REDIRECT_URI=https://app.company.com/oauth/callback

# Application Ports
FRONTEND_PORT=3000
BACKEND_PORT=8000

# Other Configuration
SECRET_KEY=generate_a_random_secret_key_here
```

## Use Cases

### Use Case 1: Development with Containerized DB

**Scenario**: Local development and testing

```bash
Database deployment: 1. Containerized (Docker)
Database type: 1. PostgreSQL 15
```

**Result**:
- PostgreSQL runs in Docker alongside application
- Quick setup, no external dependencies
- Data persists in Docker volume
- Perfect for dev/test environments

### Use Case 2: Production with AWS RDS

**Scenario**: Production deployment using existing AWS RDS PostgreSQL instance

```bash
Database deployment: 2. External PostgreSQL
Database host: myapp.c9aksdjf.us-west-2.rds.amazonaws.com
Database port: 5432
Database name: production_db
Database username: app_prod_user
Database password: [secure password]
```

**Result**:
- Application connects to RDS instance
- Benefits from RDS features (backups, Multi-AZ, read replicas)
- Database lifecycle independent of application
- Can share database across multiple deployments

### Use Case 3: Staging with Existing PostgreSQL

**Scenario**: Staging environment using company's existing PostgreSQL server

```bash
Database deployment: 2. External PostgreSQL
Database host: db.staging.company.internal
Database port: 5432
Database name: myapp_staging
Database username: staging_user
Database password: [secure password]
```

**Result**:
- Application connects to existing database server
- Uses company's existing database infrastructure
- Centralized database management

## Benefits

### For External Databases

✅ **Separation of Concerns**: Database lifecycle independent of application
✅ **Enterprise Features**: Use RDS, Aurora, or managed database services
✅ **Shared Resources**: Multiple applications can use the same database server
✅ **Existing Infrastructure**: Leverage current database investments
✅ **Better Backups**: Use enterprise backup solutions
✅ **Scalability**: Easier to scale database separately

### For Containerized Databases

✅ **Simple Setup**: Everything in one stack
✅ **Quick Development**: No external dependencies
✅ **Isolated**: Each deployment has its own database
✅ **Cost-Effective**: No separate database server costs
✅ **Portable**: Easy to move between environments

## Security Considerations

### Containerized Database
- ⚠️ **Credentials in .env file**: Database password stored on EC2 instance
- ✅ **Network Isolation**: Database not exposed outside Docker network
- ✅ **Volume Encryption**: Can use encrypted EBS volumes

### External Database
- ⚠️ **Credentials in .env file**: Database password stored on EC2 instance
- ⚠️ **Network Access**: External database must be accessible from EC2
- ⚠️ **CloudFormation Parameters**: Credentials visible in AWS Console if using parameters
- ✅ **Database Security**: Managed by database server (RDS security groups, etc.)

### Recommendations

1. **Use AWS Secrets Manager** for production database credentials
2. **Enable SSL/TLS** for database connections
3. **Use VPC Security Groups** to restrict database access
4. **Regular Password Rotation** for database users
5. **Enable Database Encryption** at rest and in transit

## Migration Path

### From Containerized to External

1. **Backup containerized database**:
   ```bash
   docker exec db pg_dump -U app_user app_database > backup.sql
   ```

2. **Create external database** (RDS, etc.)

3. **Restore data**:
   ```bash
   psql -h external-db.amazonaws.com -U app_user -d app_database < backup.sql
   ```

4. **Regenerate configuration** with external database option

5. **Update .env** with new connection details

6. **Redeploy application**

### From External to Containerized

1. **Backup external database**:
   ```bash
   pg_dump -h external-db.com -U app_user -d app_database > backup.sql
   ```

2. **Regenerate configuration** with containerized option

3. **Deploy with new docker-compose.yml**

4. **Restore data** to containerized database:
   ```bash
   docker exec -i db psql -U app_user app_database < backup.sql
   ```

## Troubleshooting

### External Database Connection Issues

**Problem**: Application can't connect to external database

**Solutions**:
1. **Check network access**:
   ```bash
   # From EC2 instance
   telnet db.example.com 5432
   ```

2. **Verify credentials**:
   ```bash
   # Test connection
   psql -h db.example.com -U app_user -d app_database
   ```

3. **Check security groups**:
   - EC2 security group allows outbound to database port
   - Database security group allows inbound from EC2

4. **Verify DNS resolution**:
   ```bash
   nslookup db.example.com
   ```

### Containerized Database Issues

**Problem**: Database container won't start

**Solutions**:
1. **Check logs**:
   ```bash
   docker logs db
   ```

2. **Verify volume permissions**:
   ```bash
   docker volume inspect postgres_data
   ```

3. **Check environment variables**:
   ```bash
   docker exec db env | grep POSTGRES
   ```

## Version Compatibility

- **Python Agent**: v1.0.0+
- **Claude Agent**: v1.0.0+
- **Docker Compose**: v3.8+
- **PostgreSQL**: 14, 15
- **MySQL**: 8.x
- **MariaDB**: Latest

## Files Modified

1. ✅ `cloudformation-deployment-agent.json` - Added database deployment prompts
2. ✅ `cloudformation-agent.py` - Added conditional logic and project directory creation
3. ✅ `.claude/agents/cloudformation-deployer/agent.json` - Updated instructions
4. ✅ `EXTERNAL-DATABASE-FEATURE.md` - This documentation

## Future Enhancements

Potential future additions:
- AWS RDS provisioning via CloudFormation
- MongoDB support
- Connection pooling configuration
- Database migration scripts
- Health check endpoints
- Read replica support

## Summary

The external database feature provides flexibility to choose between:
- **Containerized**: Simple, self-contained, perfect for dev/test
- **External**: Production-ready, leverages existing infrastructure

Combined with automatic project directory creation, these features make the agent even more powerful and user-friendly.
