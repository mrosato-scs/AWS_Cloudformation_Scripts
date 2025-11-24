# Claude Agent Installation Guide

## Global Installation (Recommended)

The CloudFormation deployer agent has been installed globally and is now available in **all your projects** when using Claude Code.

### Installation Location

```
C:\Users\MichaelRosato\.claude\agents\cloudformation-deployer\
├── agent.json    (Agent configuration)
└── README.md     (Documentation)
```

### How to Use from Any Project

From any project directory in Claude Code, you can now invoke:

```
@cloudformation-deployer deploy my application
```

The agent will be available regardless of which project you're working in.

## Usage Examples

### From Your SCS Time Management Project

```bash
cd C:\_rosato_code\PythonProject\SCS_Employee_TimeMgmt

# Use the agent
@cloudformation-deployer deploy a staging environment
```

### From a New Django Project

```bash
cd C:\_rosato_code\MyDjangoApp

# Use the same agent
@cloudformation-deployer deploy this Django application
```

### From Any Other Project

```bash
cd /path/to/any/project

# Agent is always available
@cloudformation-deployer list my deployments
```

## What the Agent Can Do

### 1. Deploy Applications
```
@cloudformation-deployer deploy my application
```
- Gathers requirements interactively
- Generates CloudFormation templates
- Deploys to AWS automatically
- Monitors progress and verifies deployment

### 2. List Deployments
```
@cloudformation-deployer list my deployments
```
- Shows all CloudFormation stacks
- Displays deployment IDs and domains
- Shows status and creation time

### 3. Destroy Deployments
```
@cloudformation-deployer destroy deployment-id-12345
```
- Finds deployment by ID or name
- Shows resources to be deleted
- Requires double confirmation
- Verifies cleanup

### 4. Generate Configuration Only
```
@cloudformation-deployer generate config for my React app
```
- Creates files without deploying
- Useful for review or CI/CD

## Agent Features

### Fully Autonomous
- ✅ Interactively gathers all requirements
- ✅ Validates inputs and AWS credentials
- ✅ Generates all necessary files
- ✅ Deploys to AWS automatically
- ✅ Monitors deployment progress
- ✅ Verifies SSL certificates
- ✅ Checks application health

### Intelligent Error Handling
- ✅ Diagnoses CloudFormation errors
- ✅ Suggests fixes for common issues
- ✅ Handles SSL certificate failures
- ✅ Manages resource conflicts
- ✅ Provides clear status updates

### Comprehensive Support
- ✅ Multiple frameworks (Reflex, Django, Flask, Node.js, React)
- ✅ Multiple databases (PostgreSQL, MySQL, MariaDB)
- ✅ Multiple OAuth providers (Azure AD, Google, GitHub, Auth0)
- ✅ All AWS regions

## Template Files Location

The agent uses these base templates from your CloudFormation scripts directory:

```
C:\_rosato_code\_AWS_Cloudformation_Scripts\
├── scs-time-management-deployment.yaml
├── deploy-scs-time-management.ps1
├── deploy-scs-time-management-interactive.sh
├── destroy-scs-deployment.ps1
└── destroy-scs-deployment.sh
```

Make sure these files remain in this location as the agent references them for generating new project configurations.

## Updating the Agent

If you need to update the agent in the future:

```bash
# Copy updated files
cp C:/_rosato_code/_AWS_Cloudformation_Scripts/.claude/agents/cloudformation-deployer/agent.json \
   C:/Users/MichaelRosato/.claude/agents/cloudformation-deployer/

cp C:/_rosato_code/_AWS_Cloudformation_Scripts/.claude/agents/cloudformation-deployer/README.md \
   C:/Users/MichaelRosato/.claude/agents/cloudformation-deployer/
```

Or on Windows PowerShell:

```powershell
Copy-Item C:\_rosato_code\_AWS_Cloudformation_Scripts\.claude\agents\cloudformation-deployer\* `
          C:\Users\MichaelRosato\.claude\agents\cloudformation-deployer\ -Recurse -Force
```

## Verifying Installation

Check that the agent is installed:

```bash
ls C:/Users/MichaelRosato/.claude/agents/cloudformation-deployer/
```

You should see:
- `agent.json`
- `README.md`

## How Claude Code Finds Agents

Claude Code looks for agents in two places (in order):

1. **Project-local agents**: `./.claude/agents/` (in current project)
2. **Global agents**: `~/.claude/agents/` (in user home directory)

Since we installed to the global location, the agent is available everywhere.

## Alternative: Project-Specific Installation

If you prefer the agent only in specific projects, you can copy it to the project's `.claude/agents/` directory instead:

```bash
# For a specific project
mkdir -p /path/to/project/.claude/agents/cloudformation-deployer
cp C:/_rosato_code/_AWS_Cloudformation_Scripts/.claude/agents/cloudformation-deployer/* \
   /path/to/project/.claude/agents/cloudformation-deployer/
```

## Sharing with Team

To share this agent with your team:

1. Commit the agent to your Git repository:
   ```bash
   cd C:\_rosato_code\_AWS_Cloudformation_Scripts
   git add .claude/agents/cloudformation-deployer/
   git commit -m "Add CloudFormation deployment agent"
   git push
   ```

2. Team members can install it globally:
   ```bash
   git clone <your-repo>
   cp -r .claude/agents/cloudformation-deployer ~/.claude/agents/
   ```

3. Or use it project-specific by cloning the repo.

## Troubleshooting

### Agent Not Found

If you get "agent not found" error:

1. Verify installation:
   ```bash
   ls -la ~/.claude/agents/cloudformation-deployer/
   ```

2. Check agent.json exists and is valid JSON:
   ```bash
   cat ~/.claude/agents/cloudformation-deployer/agent.json | python -m json.tool
   ```

3. Restart Claude Code

### Agent Not Working

If the agent is found but not working:

1. Check that base templates exist:
   ```bash
   ls C:\_rosato_code\_AWS_Cloudformation_Scripts/scs-time-management-deployment.yaml
   ```

2. Verify AWS CLI is configured:
   ```bash
   aws sts get-caller-identity
   ```

3. Check agent logs in Claude Code

## Advanced Configuration

You can customize the agent by editing:

```
C:\Users\MichaelRosato\.claude\agents\cloudformation-deployer\agent.json
```

### Example Customizations

**Change default region:**
```json
{
  "configuration": {
    "default_region": "us-east-1"  // Change from us-west-2
  }
}
```

**Change default instance types:**
```json
{
  "configuration": {
    "instance_types": {
      "dev": "t3.micro",      // Smaller for dev
      "staging": "t3.small",  // Smaller for staging
      "production": "t3.xlarge"  // Larger for production
    }
  }
}
```

**Add new framework:**
```json
{
  "configuration": {
    "supported_frameworks": [
      "reflex",
      "django",
      "flask",
      "nodejs",
      "nextjs",
      "custom",
      "rails"  // Add Ruby on Rails
    ]
  }
}
```

## Related Documentation

- **Agent Documentation**: `C:\Users\MichaelRosato\.claude\agents\cloudformation-deployer\README.md`
- **Complete Solution Guide**: `C:\_rosato_code\_AWS_Cloudformation_Scripts\COMPLETE-SOLUTION.md`
- **Usage Examples**: `C:\_rosato_code\_AWS_Cloudformation_Scripts\AGENT-USAGE-GUIDE.md`

## Summary

✅ **Agent installed globally**: Available in all projects
✅ **Location**: `~/.claude/agents/cloudformation-deployer/`
✅ **Usage**: `@cloudformation-deployer deploy my application`
✅ **Works from**: Any project directory in Claude Code

You can now use the CloudFormation deployer agent from any project!
