#!/usr/bin/env python3
"""
CloudFormation Deployment Agent
Automated AWS deployment agent for web applications with HTTPS, Docker, and OAuth support

Usage:
    python cloudformation-agent.py --project myapp
    python cloudformation-agent.py --config cloudformation-deployment-agent.json
"""

import json
import os
import re
import sys
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Any, Optional
import argparse
import subprocess


class CloudFormationAgent:
    """Agent for automating AWS CloudFormation deployments"""

    def __init__(self, config_file: str = "cloudformation-deployment-agent.json"):
        """Initialize the agent with configuration"""
        self.config_path = Path(config_file)
        self.config = self._load_config()
        self.answers: Dict[str, Any] = {}
        self.deployment_id = ""
        self.output_dir = Path.cwd()

    def _load_config(self) -> Dict:
        """Load agent configuration from JSON file"""
        if not self.config_path.exists():
            raise FileNotFoundError(f"Configuration file not found: {self.config_path}")

        with open(self.config_path, 'r') as f:
            return json.load(f)

    def _validate_input(self, value: str, validation: str) -> bool:
        """Validate user input against regex pattern"""
        if not validation:
            return True
        return bool(re.match(validation, value))

    def _prompt_user(self, prompt_config: Dict) -> Any:
        """Prompt user for input based on configuration"""
        question = prompt_config['question']
        prompt_type = prompt_config['type']
        required = prompt_config.get('required', False)
        default = prompt_config.get('default')
        validation = prompt_config.get('validation', '')

        while True:
            if prompt_type == 'choice':
                print(f"\n{question}")
                options = prompt_config['options']
                for idx, option in enumerate(options, 1):
                    print(f"  {idx}. {option['label']}")

                default_idx = next((i for i, opt in enumerate(options, 1)
                                  if opt['value'] == default), 1) if default else 1

                choice = input(f"Select option (1-{len(options)}) [default: {default_idx}]: ").strip()

                if not choice:
                    choice = str(default_idx)

                try:
                    idx = int(choice) - 1
                    if 0 <= idx < len(options):
                        return options[idx]['value']
                    else:
                        print("Invalid selection. Please try again.")
                except ValueError:
                    print("Please enter a number.")

            elif prompt_type == 'number':
                default_str = f" [default: {default}]" if default else ""
                value = input(f"{question}{default_str}: ").strip()

                if not value and default is not None:
                    return default

                try:
                    num_value = int(value)
                    if self._validate_input(str(num_value), validation):
                        return num_value
                    else:
                        print("Invalid format. Please try again.")
                except ValueError:
                    print("Please enter a valid number.")

            else:  # text
                default_str = f" [default: {default}]" if default else ""
                value = input(f"{question}{default_str}: ").strip()

                if not value and default is not None:
                    return default

                if not value and required:
                    print("This field is required.")
                    continue

                if value and validation and not self._validate_input(value, validation):
                    print("Invalid format. Please try again.")
                    continue

                return value

    def gather_requirements(self):
        """Phase 1: Gather project requirements from user"""
        print("\n" + "=" * 60)
        print("CloudFormation Deployment Agent - Requirements Gathering")
        print("=" * 60)

        phase = next(p for p in self.config['workflow']['phases']
                    if p['name'] == 'requirements-gathering')

        for prompt_config in phase['prompts']:
            # Check if prompt is conditional
            if 'conditional' in prompt_config:
                cond = prompt_config['conditional']
                field = cond.get('field')
                # Support both 'value' and 'values' for conditional logic
                required_values = cond.get('values', [cond.get('value')])
                if field and field in self.answers:
                    if self.answers[field] not in required_values:
                        continue  # Skip this prompt

            prompt_id = prompt_config['id']
            answer = self._prompt_user(prompt_config)
            self.answers[prompt_id] = answer

        # Generate deployment ID
        project_name = self.answers['project_name']
        timestamp = datetime.now().strftime('%Y%m%d-%H%M%S')
        self.deployment_id = f"{project_name}-{timestamp}"
        self.answers['deployment_id'] = self.deployment_id
        self.answers['timestamp'] = timestamp
        self.answers['username'] = os.getenv('USER', os.getenv('USERNAME', 'unknown'))

        print("\n" + "-" * 60)
        print("Requirements Summary:")
        print("-" * 60)
        for key, value in self.answers.items():
            print(f"  {key}: {value}")
        print("-" * 60)

        confirm = input("\nProceed with these settings? (yes/no): ").strip().lower()
        if confirm not in ['yes', 'y']:
            print("Deployment cancelled.")
            sys.exit(0)

    def _substitute_variables(self, content: str) -> str:
        """Replace template variables with actual values"""
        result = content
        for key, value in self.answers.items():
            placeholder = f"{{{key}}}"
            result = result.replace(placeholder, str(value))
        return result

    def _load_template_file(self, template_name: str) -> str:
        """Load template file content"""
        template_mapping = self.config.get('templates', {})
        template_file = template_mapping.get(template_name)

        if not template_file:
            return ""

        template_path = self.config_path.parent / template_file
        if not template_path.exists():
            print(f"Warning: Template file not found: {template_path}")
            return ""

        with open(template_path, 'r') as f:
            return f.read()

    def generate_templates(self):
        """Phase 2: Generate CloudFormation templates"""
        print("\n" + "=" * 60)
        print("Generating CloudFormation Templates")
        print("=" * 60)

        phase = next(p for p in self.config['workflow']['phases']
                    if p['name'] == 'template-generation')

        for action in phase['actions']:
            if action['action'] == 'create_file':
                output_file = self._substitute_variables(action['output'])
                output_path = self.output_dir / output_file

                print(f"\nCreating: {output_file}")

                # Load base template
                template_content = self._load_template_file(action.get('template', ''))

                if template_content:
                    # Apply substitutions
                    content = self._substitute_variables(template_content)

                    # Write output file
                    with open(output_path, 'w') as f:
                        f.write(content)

                    print(f"  ✓ Created: {output_path}")
                else:
                    print(f"  ⚠ Skipped: Template not found")

    def generate_scripts(self):
        """Phase 3: Generate deployment and cleanup scripts"""
        print("\n" + "=" * 60)
        print("Generating Deployment Scripts")
        print("=" * 60)

        phase = next(p for p in self.config['workflow']['phases']
                    if p['name'] == 'script-generation')

        for action in phase['actions']:
            if action['action'] == 'create_file':
                output_file = self._substitute_variables(action['output'])
                output_path = self.output_dir / output_file

                print(f"\nCreating: {output_file}")

                # Load base template
                template_content = self._load_template_file(action.get('template', ''))

                if template_content:
                    # Apply substitutions
                    content = self._substitute_variables(template_content)

                    # Write output file
                    with open(output_path, 'w') as f:
                        f.write(content)

                    # Make executable if specified
                    if action.get('executable', False):
                        os.chmod(output_path, 0o755)

                    print(f"  ✓ Created: {output_path}")
                else:
                    print(f"  ⚠ Skipped: Template not found")

    def generate_docker_config(self):
        """Phase 4: Generate Docker and Nginx configurations"""
        print("\n" + "=" * 60)
        print("Generating Docker Configuration")
        print("=" * 60)

        # This phase would generate docker-compose.yml and nginx.conf
        # based on the application framework selected

        framework = self.answers.get('application_framework')
        print(f"\nGenerating configuration for: {framework}")

        # Create basic docker-compose.yml structure
        docker_compose = self._create_docker_compose()
        output_path = self.output_dir / "docker-compose.yml"

        with open(output_path, 'w') as f:
            f.write(docker_compose)

        print(f"  ✓ Created: docker-compose.yml")

        # Create Nginx configuration
        nginx_config = self._create_nginx_config()
        output_path = self.output_dir / "nginx.conf.template"

        with open(output_path, 'w') as f:
            f.write(nginx_config)

        print(f"  ✓ Created: nginx.conf.template")

        # Create .env.example
        env_example = self._create_env_example()
        output_path = self.output_dir / ".env.example"

        with open(output_path, 'w') as f:
            f.write(env_example)

        print(f"  ✓ Created: .env.example")

    def _create_env_example(self) -> str:
        """Generate .env.example file"""
        database_deployment = self.answers.get('database_deployment', 'container')
        domain = self.answers.get('domain_name')

        env = f"""# Application Configuration
APP_NAME={self.answers.get('project_name')}
DOMAIN_NAME={domain}

"""

        if database_deployment == 'container':
            env += """# Database Configuration (Containerized)
POSTGRES_USER=app_user
POSTGRES_PASSWORD=change_me_in_production
POSTGRES_DB=app_database
POSTGRES_URL=postgresql://app_user:change_me_in_production@db:5432/app_database

"""
        else:
            # External database
            db_host = self.answers.get('database_host', 'db.example.com')
            db_port = self.answers.get('database_port', 5432)
            db_name = self.answers.get('database_name', 'myapp')
            db_user = self.answers.get('database_username', 'dbuser')

            db_type = 'postgresql' if 'postgres' in database_deployment else 'mysql'

            env += f"""# External Database Configuration
DATABASE_HOST={db_host}
DATABASE_PORT={db_port}
DATABASE_NAME={db_name}
DATABASE_USERNAME={db_user}
DATABASE_PASSWORD=CHANGE_THIS_PASSWORD
POSTGRES_URL={db_type}://{db_user}:CHANGE_THIS_PASSWORD@{db_host}:{db_port}/{db_name}

"""

        # OAuth configuration based on provider
        oauth_provider = self.answers.get('oauth_provider', 'none')
        if oauth_provider != 'none':
            env += f"""# OAuth Configuration ({oauth_provider.upper()})
"""
            if oauth_provider == 'azure_ad':
                env += f"""AZURE_AD_CLIENT_ID=your_client_id
AZURE_AD_CLIENT_SECRET=your_client_secret
AZURE_AD_TENANT_ID=your_tenant_id
AZURE_AD_REDIRECT_URI=https://{domain}/oauth/callback

"""
            elif oauth_provider == 'google':
                env += f"""GOOGLE_CLIENT_ID=your_client_id
GOOGLE_CLIENT_SECRET=your_client_secret
GOOGLE_REDIRECT_URI=https://{domain}/oauth/callback

"""
            elif oauth_provider == 'github':
                env += f"""GITHUB_CLIENT_ID=your_client_id
GITHUB_CLIENT_SECRET=your_client_secret
GITHUB_REDIRECT_URI=https://{domain}/oauth/callback

"""
            elif oauth_provider == 'auth0':
                env += f"""AUTH0_DOMAIN=your_domain.auth0.com
AUTH0_CLIENT_ID=your_client_id
AUTH0_CLIENT_SECRET=your_client_secret
AUTH0_REDIRECT_URI=https://{domain}/oauth/callback

"""

        env += """# Application Ports
FRONTEND_PORT={frontend_port}
BACKEND_PORT={backend_port}

# Other Configuration
SECRET_KEY=generate_a_random_secret_key_here
""".format(
            frontend_port=self.answers.get('frontend_port', 3000),
            backend_port=self.answers.get('backend_port', 8000)
        )

        return env

    def _create_docker_compose(self) -> str:
        """Generate docker-compose.yml based on framework and database deployment type"""
        database_deployment = self.answers.get('database_deployment', 'container')
        db_type = self.answers.get('database_type', 'postgres:15-alpine')
        frontend_port = self.answers.get('frontend_port', 3000)
        backend_port = self.answers.get('backend_port', 8000)

        compose = "version: '3.8'\n\nservices:\n"

        # Only add db service if containerized
        if database_deployment == 'container':
            compose += f"""  db:
    image: {db_type}
    environment:
      POSTGRES_USER: ${{POSTGRES_USER}}
      POSTGRES_PASSWORD: ${{POSTGRES_PASSWORD}}
      POSTGRES_DB: ${{POSTGRES_DB}}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - app_network
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $POSTGRES_USER"]
      interval: 10s
      timeout: 5s
      retries: 5

"""

        # Web service
        compose += f"""  web:
    build: .
    ports:
      - "{frontend_port}:{frontend_port}"
"""

        if backend_port > 0:
            compose += f"      - \"{backend_port}:{backend_port}\"\n"

        compose += """    env_file:
      - .env
"""

        # Add depends_on only for containerized database
        if database_deployment == 'container':
            compose += """    depends_on:
      db:
        condition: service_healthy
"""

        compose += """    networks:
      - app_network
    volumes:
      - app_state:/app/.states
      - app_web:/app/.web

volumes:
"""

        # Only add postgres_data volume for containerized database
        if database_deployment == 'container':
            compose += "  postgres_data:\n"

        compose += """  app_state:
  app_web:

networks:
  app_network:
    driver: bridge
"""

        return compose

    def _create_nginx_config(self) -> str:
        """Generate Nginx configuration template"""
        domain = self.answers.get('domain_name')
        frontend_port = self.answers.get('frontend_port', 3000)
        backend_port = self.answers.get('backend_port', 8000)

        config = f"""# HTTP - Redirect to HTTPS
server {{
    listen 80;
    server_name {domain};

    location /.well-known/acme-challenge/ {{
        root /var/www/certbot;
    }}

    location / {{
        return 301 https://$server_name$request_uri;
    }}
}}

# HTTPS - Main application
server {{
    listen 443 ssl;
    http2 on;
    server_name {domain};

    ssl_certificate /etc/nginx/ssl/{domain}.crt;
    ssl_certificate_key /etc/nginx/ssl/{domain}.key;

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

    location / {{
        proxy_pass http://localhost:{frontend_port};
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 86400;
    }}
"""

        if backend_port > 0:
            config += f"""
    location /_event {{
        proxy_pass http://localhost:{backend_port};
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_read_timeout 86400;
    }}
"""

        config += "}\n"
        return config

    def generate_documentation(self):
        """Phase 5: Generate deployment documentation"""
        print("\n" + "=" * 60)
        print("Generating Documentation")
        print("=" * 60)

        readme = self._create_readme()
        output_path = self.output_dir / f"{self.answers['project_name']}-DEPLOYMENT-README.md"

        with open(output_path, 'w') as f:
            f.write(readme)

        print(f"  ✓ Created: {output_path.name}")

        quickstart = self._create_quickstart()
        output_path = self.output_dir / f"{self.answers['project_name']}-QUICKSTART.md"

        with open(output_path, 'w') as f:
            f.write(quickstart)

        print(f"  ✓ Created: {output_path.name}")

    def _create_readme(self) -> str:
        """Generate comprehensive README"""
        project = self.answers['project_name']
        domain = self.answers['domain_name']
        database_deployment = self.answers.get('database_deployment', 'container')

        # Database description based on deployment type
        if database_deployment == 'container':
            db_desc = f"{self.answers.get('database_type')} (Containerized)"
        else:
            db_type = 'PostgreSQL' if 'postgres' in database_deployment else 'MySQL'
            db_host = self.answers.get('database_host')
            db_desc = f"{db_type} (External - {db_host})"

        return f"""# {project.upper()} - Deployment Guide

## Overview

Automated deployment for {project} using AWS CloudFormation, Docker, Nginx, and Let's Encrypt SSL.

- **Domain**: {domain}
- **Framework**: {self.answers.get('application_framework')}
- **Database**: {db_desc}
- **Deployment ID**: {self.deployment_id}

## Quick Start

### Deploy

```bash
# Windows
.\\deploy-{project}.ps1

# Linux/Mac
./deploy-{project}.sh
```

### Destroy

```bash
# Windows
.\\destroy-{project}.ps1 -DeploymentId {self.deployment_id}

# Linux/Mac
./destroy-{project}.sh -d {self.deployment_id}
```

## Architecture

- **EC2 Instance**: {self.answers.get('instance_type')}
- **Database**: PostgreSQL in Docker container
- **Reverse Proxy**: Nginx with HTTP/2
- **SSL**: Let's Encrypt with auto-renewal
- **DNS**: Route53 A record

## Generated Files

- `{project}-deployment.yaml` - CloudFormation template
- `{project}-parameters.json` - Deployment parameters
- `deploy-{project}.ps1` - Windows deployment script
- `deploy-{project}.sh` - Linux/Mac deployment script
- `destroy-{project}.ps1` - Windows cleanup script
- `destroy-{project}.sh` - Linux/Mac cleanup script
- `docker-compose.yml` - Container orchestration
- `nginx.conf.template` - Nginx configuration

## Next Steps

1. Review generated CloudFormation template
2. Update parameters file with your credentials
3. Run deployment script
4. Access application at: https://{domain}

## Support

For issues, check:
- CloudFormation events in AWS Console
- `/var/log/user-data.log` on EC2 instance
- Docker container logs: `docker logs <container>`
"""

    def _create_quickstart(self) -> str:
        """Generate quick start guide"""
        project = self.answers['project_name']

        return f"""# {project.upper()} - Quick Start

## One-Command Deployment

```bash
./deploy-{project}.sh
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
**https://{self.answers.get('domain_name')}**

## Monitoring

```bash
# View deployment logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'tail -f /var/log/user-data.log'

# View application logs
ssh -i your-key.pem ec2-user@<PUBLIC_IP> 'docker logs -f web'
```

## Cleanup

```bash
./destroy-{project}.sh -d {self.deployment_id}
```
"""

    def run(self):
        """Execute the complete agent workflow"""
        try:
            print(f"\n{self.config['name']} v{self.config['version']}")
            print(self.config['description'])

            # Execute workflow phases
            self.gather_requirements()

            # Create project directory after gathering requirements
            project_name = self.answers['project_name']
            project_dir = self.output_dir / f"{project_name}-deployment"
            project_dir.mkdir(parents=True, exist_ok=True)
            self.output_dir = project_dir

            print(f"\n📁 Created project directory: {project_dir}")

            self.generate_templates()
            self.generate_scripts()
            self.generate_docker_config()
            self.generate_documentation()

            print("\n" + "=" * 60)
            print("✓ Deployment Configuration Complete!")
            print("=" * 60)
            print(f"\nGenerated files in: {self.output_dir}")
            print(f"\nNext steps:")
            print(f"1. cd {project_name}-deployment")
            print(f"2. Review the generated files")
            print(f"3. Run: ./deploy-{project_name}.sh")
            print("\n" + "=" * 60)

        except KeyboardInterrupt:
            print("\n\nDeployment cancelled by user.")
            sys.exit(1)
        except Exception as e:
            print(f"\nError: {e}")
            sys.exit(1)


def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(
        description='CloudFormation Deployment Agent'
    )
    parser.add_argument(
        '--config',
        default='cloudformation-deployment-agent.json',
        help='Path to agent configuration file'
    )
    parser.add_argument(
        '--output-dir',
        default='.',
        help='Output directory for generated files'
    )

    args = parser.parse_args()

    agent = CloudFormationAgent(args.config)
    agent.output_dir = Path(args.output_dir)
    agent.run()


if __name__ == '__main__':
    main()
