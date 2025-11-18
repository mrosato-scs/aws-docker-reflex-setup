# Quick Start Guide - Interactive Deployment

This guide will help you deploy your Reflex application to AWS using the interactive deployment scripts. The scripts will prompt you for all necessary configuration values.

## Prerequisites

Before running the deployment scripts, ensure you have:

1. **AWS CLI** installed and configured with credentials
2. **Docker** installed and running
3. **AWS Account** with appropriate permissions
4. **(For HTTPS)** An SSL certificate in AWS Certificate Manager (ACM)
5. **(For Custom Domain)** A Route53 hosted zone for your domain

**✅ FIXED**: The missing `requirements.txt` error has been resolved! The project now includes a production-ready `requirements.txt` file with all necessary Reflex dependencies.

## Choose Your Script

### For Windows (PowerShell)

Best if you're using PyCharm terminal with PowerShell or CMD:

```powershell
# Navigate to project directory
cd C:\_rosato_code\PythonProject\AWS_Docker_Setup

# Run PowerShell deployment script
.\scripts\deploy-staging.ps1
```

### For Bash (Git Bash/WSL/Linux/Mac)

If you have Git Bash, WSL, or are on Mac/Linux:

```bash
# Navigate to project directory
cd /c/_rosato_code/PythonProject/AWS_Docker_Setup

# Make script executable (first time only)
chmod +x scripts/deploy-staging.sh

# Run deployment script
./scripts/deploy-staging.sh deploy
```

## What the Script Will Ask You

The script will prompt you for the following configuration values:

### 1. AWS Configuration
- **AWS Region**: Which AWS region to deploy to (default: us-east-1)
- **AWS Account ID**: Your 12-digit AWS account ID (auto-detected if possible)
- **ECR Repository**: Name for your Docker image repository (default: reflex-app)
- **Stack Name**: CloudFormation stack name (default: reflex-staging)

### 2. SSL Certificate (Required for HTTPS)
- **Certificate ARN**: The ARN of your ACM certificate
  - Example: `arn:aws:acm:us-east-1:123456789012:certificate/xxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`
  - Must be in `ISSUED` status
  - Must be in the same region as deployment

### 3. Domain Configuration
- **Base Domain**: Your root domain (e.g., `yourdomain.com`)
- **Staging Subdomain**: Subdomain for staging (default: staging)
  - Full URL will be: `staging.yourdomain.com`

### 4. Route53 Configuration
- **Hosted Zone ID**: The ID of your Route53 hosted zone
  - Example: `Z1234567890ABC`
  - Find this in Route53 console

### 5. Database Configuration
- **Database Password**: Password for RDS PostgreSQL database
  - Default: `StagingPassword123!`
  - Should be secure for production use

### 6. ECS Configuration
- **Desired Task Count**: Number of containers to run (1-6)
  - Default: 2
  - More tasks = higher availability + higher cost

## Example Session

Here's what a typical deployment session looks like with the **NEW Interactive Navigation Menu**:

```
╔══════════════════════════════════════════════╗
║   Reflex Staging Deployment Script          ║
╚══════════════════════════════════════════════╝

========================================
Configuration Setup
========================================

✓ Auto-detected AWS Account ID: 123456789012

AWS Region
Current value: us-east-1

  [1] Enter new value
  [2] Keep current value
  [b] Go back to previous question
  [r] Restart configuration from beginning
  [c] Cancel deployment

Choose option: 2

AWS Account ID
Current value: 123456789012

  [1] Enter new value
  [2] Keep current value
  [b] Go back to previous question
  [r] Restart configuration from beginning
  [c] Cancel deployment

Choose option: 2

ECR Repository name
Current value: reflex-app

  [1] Enter new value
  [2] Keep current value
  [b] Go back to previous question
  [r] Restart configuration from beginning
  [c] Cancel deployment

Choose option: 2

... (continues for all configuration items)

========================================
Configuration Summary
========================================

AWS Region:          us-east-1
AWS Account ID:      123456789012
ECR Repository:      reflex-app
Stack Name:          reflex-staging
Certificate ARN:     arn:aws:acm:us-east-1:123456789012:certificate/a...
Domain:              staging.myapp.com
Hosted Zone ID:      Z1234567890ABC
Database Password:   MySec***
Desired Task Count:  2

  [1] Proceed with deployment
  [2] Edit configuration (go back)
  [3] Restart from beginning
  [4] Cancel

Choose option (1-4): 1

ℹ Saving configuration to .env.staging...
✓ Configuration saved to .env.staging
```

## New Navigation Features

The scripts now include an **interactive navigation menu** at every step! You can:

### Navigation Options

At each prompt, you have these options:

- **[1] Enter new value** - Type a new value for this configuration
- **[2] Keep current value** - Use the existing/default value
- **[b] Go back** - Return to the previous question
- **[r] Restart** - Start configuration from the beginning
- **[c] Cancel** - Exit the deployment without changes

### No More Getting Stuck!

**Before**: If you made a mistake, you had to Ctrl+C and start over

**Now**: Just press `b` to go back and fix it!

### Example Navigation Scenarios

#### Scenario 1: Made a typo
```
Certificate ARN
Current value: arn:aws:acm:us-east-1:123456789012:certificate/wrong

Choose option: 1
Enter value: arn:aws:acm:us-east-1:123456789012:certificate/correct
```

#### Scenario 2: Want to change something earlier
```
Database Password
Current value: StagingPassword123!

Choose option: b      <- Go back
... (returns to previous question)

Choose option: b      <- Go back again
... (returns to Hosted Zone ID)

Choose option: 1      <- Now edit it
Enter value: Z9876543210ZYX
```

#### Scenario 3: Want to start over
```
Number of tasks (1-6)
Current value: 2

Choose option: r      <- Restart everything
```

#### Scenario 4: Changed your mind
```
Stack Name
Current value: reflex-staging

Choose option: c      <- Cancel deployment
⚠ Deployment cancelled by user
```

## After First Run

The script saves your configuration to `.env.staging` file. On subsequent runs:

1. The script will **load previous values as defaults**
2. You can **press Enter** to keep the same value
3. Or **type a new value** to change it

This makes updates and redeployments much faster!

## Deployment Process

After configuration, the script will:

1. ✓ Check prerequisites (AWS CLI, Docker, credentials)
2. ✓ Verify SSL certificate exists and is issued
3. ✓ Verify Route53 hosted zone exists
4. ✓ Create ECR repository (if doesn't exist)
5. ✓ Build Docker image
6. ✓ Push image to ECR
7. ✓ Deploy CloudFormation stack (10-15 minutes)
8. ✓ Display deployment outputs
9. ✓ Test staging environment
10. ✓ Show cost estimate

## Deployment Time

- **First deployment**: ~15-20 minutes
- **Updates**: ~5-10 minutes

## What You Get

After successful deployment:

```
╔══════════════════════════════════════════════╗
║   Staging Environment Deployed!             ║
╚══════════════════════════════════════════════╝

Staging URL: https://staging.myapp.com

Features enabled:
  ✓ HTTPS with custom domain
  ✓ NAT Gateway for private subnets
  ✓ Managed RDS PostgreSQL
  ✓ Managed ElastiCache Redis
  ✓ Auto-scaling (2-6 tasks)
  ✓ CloudWatch monitoring
```

## Cost Estimate

The script will show estimated monthly costs:

```
Staging Environment Monthly Costs:

Compute:
  Fargate (2 tasks, 512 CPU, 1 GB):    ~$30/month

Database & Cache:
  RDS db.t3.micro:                     ~$15/month
  ElastiCache t3.micro:                ~$15/month

Networking:
  Application Load Balancer:            ~$16/month
  NAT Gateway:                          ~$32/month

Data Transfer:
  Varies by usage:                      ~$5-10/month

────────────────────────────────────────
ESTIMATED TOTAL: ~$108-113/month
```

## Getting Your SSL Certificate

If you don't have an SSL certificate yet:

### Option 1: AWS Console
1. Go to **Certificate Manager** in AWS Console
2. Click **Request a certificate**
3. Choose **Request a public certificate**
4. Enter your domain: `*.yourdomain.com` (wildcard)
5. Choose **DNS validation**
6. Click **Request**
7. Add the CNAME record to Route53 (usually automatic)
8. Wait for status to become **Issued** (5-30 minutes)

### Option 2: AWS CLI
```bash
# Request certificate
aws acm request-certificate \
  --domain-name "*.yourdomain.com" \
  --validation-method DNS \
  --region us-east-1

# Get validation records
aws acm describe-certificate \
  --certificate-arn "arn:aws:acm:..." \
  --region us-east-1
```

## Getting Your Hosted Zone ID

### AWS Console
1. Go to **Route53** in AWS Console
2. Click **Hosted zones**
3. Find your domain
4. Copy the **Hosted zone ID** (e.g., Z1234567890ABC)

### AWS CLI
```bash
aws route53 list-hosted-zones \
  --query 'HostedZones[?Name==`yourdomain.com.`].Id' \
  --output text
```

## Troubleshooting

### "AWS CLI not installed"
```bash
# Install AWS CLI
# Windows: Download from https://aws.amazon.com/cli/
# Mac: brew install awscli
# Linux: pip install awscli
```

### "AWS credentials not configured"
```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Enter default region: us-east-1
# Enter default output format: json
```

### "Docker not installed"
- Windows: Download Docker Desktop from docker.com
- Mac: Download Docker Desktop from docker.com
- Linux: `sudo apt install docker.io` (Ubuntu/Debian)

### "Certificate not found or not issued"
- Check the certificate ARN is correct
- Ensure certificate is in **ISSUED** status
- Certificate must be in the same region as deployment
- Wait a few minutes if just requested

### "Route53 Hosted Zone not found"
- Check the Hosted Zone ID is correct (format: Z1234567890ABC)
- Ensure the hosted zone exists for your domain
- Create hosted zone if needed in Route53 console

## Other Commands

### Test Staging Environment
```bash
./scripts/deploy-staging.sh test
```

### Show Cost Estimate
```bash
./scripts/deploy-staging.sh cost
```

### Show Deployment Outputs
```bash
./scripts/deploy-staging.sh outputs
```

### Delete Staging Environment
```bash
./scripts/deploy-staging.sh delete
# Will prompt for confirmation
```

## Using in PyCharm Terminal

### Configure Git Bash (Recommended)
1. Open PyCharm **Settings** (Ctrl+Alt+S)
2. Go to **Tools → Terminal**
3. Set **Shell path** to: `C:\Program Files\Git\bin\bash.exe`
4. Click **OK**
5. Restart terminal tab

### Or Use PowerShell
Just run the `.ps1` version:
```powershell
.\scripts\deploy-staging.ps1
```

## Next Steps

After deploying staging:

1. **Test your application** at the staging URL
2. **Review CloudWatch Logs** for any errors
3. **Monitor costs** in AWS Cost Explorer
4. **Deploy production** when ready using `deploy.sh`

## Production Deployment

For production with Blue/Green deployment:

```bash
# Use the production deployment script
./scripts/bluegreen-deploy.sh deploy
```

This uses the same interactive prompts but deploys to production environment with zero-downtime Blue/Green deployment capability.

## Support

- Check **MASTER_DEPLOYMENT_GUIDE.md** for comprehensive documentation
- Review **ENVIRONMENTS_GUIDE.md** for multi-environment strategy
- See **REFLEX_DEPLOYMENT_GUIDE.md** for Reflex-specific details

## Summary

1. **Install prerequisites** (AWS CLI, Docker)
2. **Get SSL certificate** in ACM (for HTTPS)
3. **Run deployment script** and follow prompts
4. **Wait 15-20 minutes** for first deployment
5. **Access your app** at staging.yourdomain.com

That's it! The interactive script handles everything else. 🚀
