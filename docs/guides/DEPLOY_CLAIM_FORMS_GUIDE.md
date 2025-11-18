# Complete Step-by-Step Guide: Deploy reflex-claim-forms to AWS Staging

## Prerequisites Checklist

Before starting, ensure you have:

- [ ] AWS Account with admin access
- [ ] AWS CLI installed and configured (`aws configure`)
- [ ] Docker Desktop installed and running
- [ ] Git Bash, WSL, or PowerShell (for running scripts)
- [ ] Access to `C:\_rosato_code\reflex-claim-forms` project
- [ ] Access to `C:\_rosato_code\PythonProject\AWS_Docker_Setup` deployment system
- [ ] A domain name with Route53 hosted zone (or ability to create one)

**Estimated Total Time**: 60-90 minutes (including AWS resource provisioning)

---

# Part 1: File Preparation (15 minutes)

## Step 1: Copy Deployment Files to Your Project

### Open Terminal and Run:

```bash
# Navigate to your claim forms project
cd C:\_rosato_code\reflex-claim-forms

# Create a backup (optional but recommended)
git add .
git commit -m "Backup before AWS deployment setup"
```

### Copy Required Files:

```bash
# Copy CloudFormation template
cp ../PythonProject/AWS_Docker_Setup/ecs-reflex-staging.yaml ./ecs-reflex-staging.yaml

# Copy deployment scripts directory
cp -r ../PythonProject/AWS_Docker_Setup/scripts ./scripts

# Copy requirements.txt template (your project might have one already)
# Check if you have requirements.txt first
if [ ! -f requirements.txt ]; then
    cp ../PythonProject/AWS_Docker_Setup/requirements.txt ./requirements.txt
fi
```

**Windows PowerShell alternative:**
```powershell
cd C:\_rosato_code\reflex-claim-forms

Copy-Item ..\PythonProject\AWS_Docker_Setup\ecs-reflex-staging.yaml -Destination .\
Copy-Item ..\PythonProject\AWS_Docker_Setup\scripts -Destination .\ -Recurse
```

### Make Scripts Executable (Git Bash/WSL/Mac):

```bash
chmod +x scripts/deploy-staging.sh
chmod +x scripts/deploy.sh
```

**Verification:**
```bash
ls -la scripts/
# Should show:
# deploy-staging.sh
# deploy-staging.ps1
# deploy.sh
```

---

## Step 2: Create Dockerfile.reflex Symlink

Your project has `docker/Dockerfile`, but the deployment script expects `Dockerfile.reflex` in the root.

### Create Symlink (Git Bash/WSL/Mac):

```bash
cd C:\_rosato_code\reflex-claim-forms
ln -s docker/Dockerfile Dockerfile.reflex
```

### Windows PowerShell Alternative:

```powershell
cd C:\_rosato_code\reflex-claim-forms
New-Item -ItemType SymbolicLink -Path Dockerfile.reflex -Target docker\Dockerfile
```

### Or Simply Copy the File:

```bash
cp docker/Dockerfile Dockerfile.reflex
```

**Verification:**
```bash
ls -la Dockerfile.reflex
# Should exist and point to docker/Dockerfile
```

---

## Step 3: Modify CloudFormation Template for Port 8009

Your app runs on port **8009**, but the template defaults to **8000**.

### Edit ecs-reflex-staging.yaml:

**Find and Replace** (3 locations):

#### Location 1: Container Port Mapping (around line 400)

**BEFORE:**
```yaml
ContainerDefinitions:
  - Name: reflex-app
    Image: !Ref ReflexImage
    PortMappings:
      - ContainerPort: 8000
        Protocol: tcp
```

**AFTER:**
```yaml
ContainerDefinitions:
  - Name: reflex-app
    Image: !Ref ReflexImage
    PortMappings:
      - ContainerPort: 8009  # ← CHANGED
        Protocol: tcp
```

#### Location 2: Health Check Command (around line 420)

**BEFORE:**
```yaml
HealthCheck:
  Command:
    - CMD-SHELL
    - curl -f http://localhost:8000/health || exit 1
  Interval: 30
  Timeout: 5
  Retries: 3
```

**AFTER:**
```yaml
HealthCheck:
  Command:
    - CMD-SHELL
    - curl -f http://localhost:8009/api/v1/health || exit 1  # ← CHANGED path too
  Interval: 30
  Timeout: 5
  Retries: 3
```

#### Location 3: Target Group Health Check (around line 280)

**BEFORE:**
```yaml
TargetGroup:
  Type: AWS::ElasticLoadBalancingV2::TargetGroup
  Properties:
    Port: 8000
    Protocol: HTTP
    HealthCheckEnabled: true
    HealthCheckPath: /health
    HealthCheckPort: '8000'
```

**AFTER:**
```yaml
TargetGroup:
  Type: AWS::ElasticLoadBalancingV2::TargetGroup
  Properties:
    Port: 8009  # ← CHANGED
    Protocol: HTTP
    HealthCheckEnabled: true
    HealthCheckPath: /api/v1/health  # ← CHANGED
    HealthCheckPort: '8009'  # ← CHANGED
```

### Quick Find & Replace:

```bash
# For Unix/Mac/Git Bash
sed -i 's/8000/8009/g' ecs-reflex-staging.yaml
sed -i 's|/health|/api/v1/health|g' ecs-reflex-staging.yaml

# Verify changes
grep "8009" ecs-reflex-staging.yaml
grep "/api/v1/health" ecs-reflex-staging.yaml
```

**Windows PowerShell:**
```powershell
(Get-Content ecs-reflex-staging.yaml) -replace '8000', '8009' | Set-Content ecs-reflex-staging.yaml
(Get-Content ecs-reflex-staging.yaml) -replace '/health', '/api/v1/health' | Set-Content ecs-reflex-staging.yaml
```

---

## Step 4: Create .env.staging Configuration File

### Generate Encryption Key First:

```bash
# Run this to generate a new Fernet encryption key
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

**Output example:**
```
vJ8kL2mN9pQ3rT6uW8xZ1aC4dF7gH0jK3lM5nP8qR1s=
```

**Copy this key!** You'll need it in the next step.

### Create .env.staging File:

```bash
cd C:\_rosato_code\reflex-claim-forms
cp .env.example .env.staging
```

### Edit .env.staging with These Values:

**Open `.env.staging` in your editor and update:**

```bash
#################################################
# STAGING ENVIRONMENT CONFIGURATION
#################################################

# Database - Will be auto-populated after deployment
DATABASE_URL=postgresql://claimforms:TEMP_PASSWORD@localhost:5432/claim_forms

# Redis - Will be auto-populated after deployment
REDIS_URL=redis://localhost:6379/0

# AWS Configuration
AWS_ACCESS_KEY_ID=YOUR_AWS_ACCESS_KEY_HERE
AWS_SECRET_ACCESS_KEY=YOUR_AWS_SECRET_KEY_HERE
AWS_DEFAULT_REGION=us-east-1

# S3 Configuration
S3_BUCKET_NAME=reflex-claim-forms-staging
S3_REGION=us-east-1

# Security - PASTE THE KEY YOU GENERATED ABOVE
ENCRYPTION_KEY=vJ8kL2mN9pQ3rT6uW8xZ1aC4dF7gH0jK3lM5nP8qR1s=

# Application Settings
ENVIRONMENT=staging
DEBUG=false
LOG_LEVEL=INFO

# API Configuration
API_TOKEN_REQUIRED=false
RATE_LIMIT_ENABLED=true
MAX_REQUESTS_PER_HOUR=1000

# CORS - Update after you know your domain
ALLOWED_CORS_ORIGINS=http://localhost:3030

# Email (Optional - leave blank for staging)
SMTP_HOST=
SMTP_PORT=587
SMTP_USERNAME=
SMTP_PASSWORD=
EMAIL_FROM=noreply@yourdomain.com

# WordPress Integration (Optional)
WORDPRESS_URL=
WORDPRESS_API_TOKEN=

# Monitoring
SENTRY_DSN=

# Feature Flags
ENABLE_EMAIL_NOTIFICATIONS=false
ENABLE_WORDPRESS_INTEGRATION=false
```

**Save the file.**

---

## Step 5: Verify Your Project Structure

After all changes, your project should look like:

```
C:\_rosato_code\reflex-claim-forms/
├── docker/
│   ├── Dockerfile                    ← Original
│   └── docker-compose.yml
├── online_claim_form/
├── reflex_api_auth/
├── scripts/                          ← NEW
│   ├── deploy-staging.sh             ← NEW
│   ├── deploy-staging.ps1            ← NEW
│   └── deploy.sh                     ← NEW
├── Dockerfile.reflex                 ← NEW (symlink or copy)
├── ecs-reflex-staging.yaml           ← NEW (modified)
├── .env.staging                      ← NEW
├── .env.example
├── requirements.txt
├── rxconfig.py
└── ... (rest of your files)
```

**Verification Command:**
```bash
cd C:\_rosato_code\reflex-claim-forms

# Check files exist
ls -la Dockerfile.reflex
ls -la ecs-reflex-staging.yaml
ls -la .env.staging
ls -la scripts/deploy-staging.sh

# All should return files (not "No such file")
```

---

# Part 2: AWS Prerequisites Setup (20 minutes)

## Step 6: Create S3 Bucket for File Uploads

### Create Bucket:

```bash
aws s3 mb s3://reflex-claim-forms-staging --region us-east-1
```

**Expected output:**
```
make_bucket: reflex-claim-forms-staging
```

### Configure Bucket:

```bash
# Enable versioning
aws s3api put-bucket-versioning \
  --bucket reflex-claim-forms-staging \
  --versioning-configuration Status=Enabled

# Block public access (security)
aws s3api put-public-access-block \
  --bucket reflex-claim-forms-staging \
  --public-access-block-configuration \
    "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket reflex-claim-forms-staging \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'
```

**Verification:**
```bash
aws s3 ls | grep reflex-claim-forms-staging
# Should show your bucket
```

---

## Step 7: Request SSL Certificate (if not already done)

### Check if you have a certificate:

```bash
aws acm list-certificates --region us-east-1
```

**If you see a certificate for your domain, note the ARN and skip to Step 8.**

### Request New Certificate:

```bash
# Replace yourdomain.com with your actual domain
aws acm request-certificate \
  --domain-name "*.yourdomain.com" \
  --subject-alternative-names "yourdomain.com" \
  --validation-method DNS \
  --region us-east-1
```

**Output:**
```json
{
    "CertificateArn": "arn:aws:acm:us-east-1:123456789012:certificate/abc123-..."
}
```

**Copy the CertificateArn!**

### Validate the Certificate:

```bash
# Get validation records
aws acm describe-certificate \
  --certificate-arn "arn:aws:acm:us-east-1:123456789012:certificate/abc123-..." \
  --region us-east-1 \
  --query 'Certificate.DomainValidationOptions'
```

**You'll see output like:**
```json
[
    {
        "DomainName": "*.yourdomain.com",
        "ValidationDomain": "yourdomain.com",
        "ResourceRecord": {
            "Name": "_abc123.yourdomain.com",
            "Type": "CNAME",
            "Value": "_xyz789.acm-validations.aws."
        }
    }
]
```

### Add DNS Record to Route53:

**Option 1: AWS Console**
1. Go to Route53 → Hosted Zones → Your domain
2. Click "Create Record"
3. Copy the Name and Value from above
4. Record type: CNAME
5. Click "Create"

**Option 2: CLI**
```bash
# Get your hosted zone ID first
aws route53 list-hosted-zones --query 'HostedZones[?Name==`yourdomain.com.`].Id' --output text

# Create the validation record (replace values)
aws route53 change-resource-record-sets \
  --hosted-zone-id Z1234567890ABC \
  --change-batch '{
    "Changes": [{
      "Action": "CREATE",
      "ResourceRecordSet": {
        "Name": "_abc123.yourdomain.com",
        "Type": "CNAME",
        "TTL": 300,
        "ResourceRecords": [{"Value": "_xyz789.acm-validations.aws."}]
      }
    }]
  }'
```

### Wait for Certificate Validation:

```bash
# Check status (takes 5-30 minutes)
aws acm describe-certificate \
  --certificate-arn "arn:aws:acm:us-east-1:123456789012:certificate/abc123-..." \
  --region us-east-1 \
  --query 'Certificate.Status'

# Wait until it shows: "ISSUED"
```

---

## Step 8: Get Your Route53 Hosted Zone ID

```bash
# List your hosted zones
aws route53 list-hosted-zones

# Or get specific zone
aws route53 list-hosted-zones \
  --query 'HostedZones[?Name==`yourdomain.com.`].[Id,Name]' \
  --output table
```

**Output:**
```
-----------------------------------------
|          ListHostedZones              |
+--------------------+------------------+
|  /hostedzone/Z1234567890ABC  |  yourdomain.com. |
+--------------------+------------------+
```

**Copy the ID**: `Z1234567890ABC` (without the `/hostedzone/` prefix)

---

## Step 9: Verify AWS Credentials

```bash
# Check you're authenticated
aws sts get-caller-identity
```

**Expected output:**
```json
{
    "UserId": "AIDAI...",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/yourname"
}
```

**Copy your Account ID** (the 12-digit number)

---

# Part 3: Deploy to AWS (30 minutes)

## Step 10: Run the Interactive Deployment Script

### For Git Bash / WSL / Mac:

```bash
cd C:\_rosato_code\reflex-claim-forms
./scripts/deploy-staging.sh deploy
```

### For Windows PowerShell:

```powershell
cd C:\_rosato_code\reflex-claim-forms
.\scripts\deploy-staging.ps1
```

---

## Step 11: Answer Interactive Prompts

The script will guide you through configuration. Here's what to enter:

### Prompt 1: AWS Region
```
AWS Region
Current value: us-east-1

  [1] Enter new value
  [2] Keep current value
  [b] Go back to previous question
  [r] Restart configuration from beginning
  [c] Cancel deployment

Choose option: 2
```
**Answer**: `2` (keep us-east-1)

### Prompt 2: AWS Account ID
```
AWS Account ID
Current value: 123456789012  (auto-detected)

Choose option: 2
```
**Answer**: `2` (use auto-detected)

### Prompt 3: ECR Repository Name
```
ECR Repository name
Current value: reflex-app

Choose option: 1
Enter value: reflex-claim-forms
```
**Answer**: `1`, then type `reflex-claim-forms`

### Prompt 4: Stack Name
```
Stack Name
Current value: reflex-staging

Choose option: 1
Enter value: claim-forms-staging
```
**Answer**: `1`, then type `claim-forms-staging`

### Prompt 5: Certificate ARN
```
Certificate ARN
Example: arn:aws:acm:us-east-1:123456789012:certificate/xxxxx

Choose option: 1
Enter value: arn:aws:acm:us-east-1:123456789012:certificate/abc123-...
```
**Answer**: `1`, then paste your Certificate ARN from Step 7

### Prompt 6: Base Domain
```
Base Domain (e.g., yourdomain.com)

Choose option: 1
Enter value: yourdomain.com
```
**Answer**: `1`, then type your domain

### Prompt 7: Staging Subdomain
```
Staging Subdomain
Current value: staging

Choose option: 1
Enter value: claim-forms-staging
```
**Answer**: `1`, then type `claim-forms-staging`

**Your final URL will be**: `https://claim-forms-staging.yourdomain.com`

### Prompt 8: Hosted Zone ID
```
Hosted Zone ID
Example: Z1234567890ABC

Choose option: 1
Enter value: Z1234567890ABC
```
**Answer**: `1`, then paste your Zone ID from Step 8

### Prompt 9: Database Password
```
Database Password
Current value: StagingPassword123!

Choose option: 1
Enter value: MySecurePassword2024!
```
**Answer**: `1`, then create a strong password (save it!)

### Prompt 10: Number of Tasks
```
Number of tasks (1-6)
Current value: 2

Choose option: 2
```
**Answer**: `2` (keep 2 tasks for staging)

### Prompt 11: Final Confirmation
```
Configuration Summary
--------------------
AWS Region:          us-east-1
AWS Account ID:      123456789012
ECR Repository:      reflex-claim-forms
Stack Name:          claim-forms-staging
Certificate ARN:     arn:aws:acm:us-east-1:123456789012:certif...
Domain:              claim-forms-staging.yourdomain.com
Hosted Zone ID:      Z1234567890ABC
Database Password:   MySec***
Desired Task Count:  2

  [1] Proceed with deployment
  [2] Edit configuration (go back)
  [3] Restart from beginning
  [4] Cancel

Choose option (1-4): 1
```
**Answer**: `1` (proceed)

---

## Step 12: Wait for Deployment

The script will now:

### Phase 1: Build Docker Image (3-5 minutes)
```
========================================
Building and Pushing Docker Image
========================================

⚠ Logging in to ECR...
✓ Logged in to ECR
⚠ Building Docker image...
[+] Building 180.5s (15/15) FINISHED
✓ Docker image built: 123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-claim-forms:staging-20240115-143022
```

### Phase 2: Push to ECR (2-3 minutes)
```
⚠ Pushing image to ECR...
The push refers to repository [123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-claim-forms]
staging-20240115-143022: digest: sha256:abc123... size: 4521
✓ Image pushed to ECR
```

### Phase 3: Deploy CloudFormation (10-15 minutes)
```
========================================
Deploying CloudFormation Stack
========================================

⚠ Validating CloudFormation template...
✓ Template validated
⚠ Creating new stack...
✓ Stack create-stack initiated
⚠ Waiting for stack to complete (this may take 10-15 minutes)...

You can watch progress in the AWS Console:
https://console.aws.amazon.com/cloudformation/home?region=us-east-1#/stacks
```

**You can open that URL in your browser to watch progress.**

### Phase 4: Display Outputs
```
========================================
Deployment Outputs
========================================

LoadBalancerDNS: claim-forms-staging-alb-123456789.us-east-1.elb.amazonaws.com
StagingURL: https://claim-forms-staging.yourdomain.com
RDSEndpoint: claim-forms-staging-rds.abc123.us-east-1.rds.amazonaws.com
RedisEndpoint: claim-forms-staging-redis.abc123.cache.amazonaws.com:6379

╔══════════════════════════════════════════════╗
║   Staging Environment Deployed!             ║
╚══════════════════════════════════════════════╝

Staging URL: https://claim-forms-staging.yourdomain.com

Features enabled:
  ✓ HTTPS with custom domain
  ✓ NAT Gateway for private subnets
  ✓ Managed RDS PostgreSQL
  ✓ Managed ElastiCache Redis
  ✓ Auto-scaling (2-6 tasks)
  ✓ CloudWatch monitoring
```

**Copy these values!** You'll need them for the next step.

---

# Part 4: Post-Deployment Configuration (15 minutes)

## Step 13: Update Environment Variables in ECS

The deployment created the infrastructure, but we need to add your specific environment variables.

### Get the Task Definition ARN:

```bash
aws ecs describe-services \
  --cluster claim-forms-staging-Cluster \
  --services claim-forms-staging-Service \
  --region us-east-1 \
  --query 'services[0].taskDefinition' \
  --output text
```

**Output**: `arn:aws:ecs:us-east-1:123456789012:task-definition/claim-forms-staging:1`

### Download Current Task Definition:

```bash
aws ecs describe-task-definition \
  --task-definition claim-forms-staging \
  --region us-east-1 \
  --query 'taskDefinition' > task-definition.json
```

### Edit task-definition.json:

Find the `environment` section in `containerDefinitions` and **add** these variables:

```json
{
  "family": "claim-forms-staging",
  "containerDefinitions": [
    {
      "name": "reflex-app",
      "image": "123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-claim-forms:staging-...",
      "environment": [
        {
          "name": "DATABASE_URL",
          "value": "postgresql://claimforms:YOUR_DB_PASSWORD@claim-forms-staging-rds.abc123.us-east-1.rds.amazonaws.com:5432/claim_forms"
        },
        {
          "name": "REDIS_URL",
          "value": "redis://claim-forms-staging-redis.abc123.cache.amazonaws.com:6379/0"
        },
        {
          "name": "ENCRYPTION_KEY",
          "value": "vJ8kL2mN9pQ3rT6uW8xZ1aC4dF7gH0jK3lM5nP8qR1s="
        },
        {
          "name": "AWS_ACCESS_KEY_ID",
          "value": "YOUR_AWS_KEY"
        },
        {
          "name": "AWS_SECRET_ACCESS_KEY",
          "value": "YOUR_AWS_SECRET"
        },
        {
          "name": "AWS_DEFAULT_REGION",
          "value": "us-east-1"
        },
        {
          "name": "S3_BUCKET_NAME",
          "value": "reflex-claim-forms-staging"
        },
        {
          "name": "S3_REGION",
          "value": "us-east-1"
        },
        {
          "name": "ENVIRONMENT",
          "value": "staging"
        },
        {
          "name": "DEBUG",
          "value": "false"
        },
        {
          "name": "API_TOKEN_REQUIRED",
          "value": "false"
        },
        {
          "name": "ALLOWED_CORS_ORIGINS",
          "value": "https://claim-forms-staging.yourdomain.com"
        }
      ]
    }
  ]
}
```

**Replace**:
- `YOUR_DB_PASSWORD` with your database password from Step 11
- `vJ8kL2mN9pQ3rT6uW8xZ1aC4dF7gH0jK3lM5nP8qR1s=` with your encryption key from Step 4
- `YOUR_AWS_KEY` and `YOUR_AWS_SECRET` with your AWS credentials
- `claim-forms-staging-rds.abc123...` with your actual RDS endpoint from Step 12
- `claim-forms-staging-redis.abc123...` with your actual Redis endpoint from Step 12
- `yourdomain.com` with your actual domain

### Register New Task Definition:

```bash
# Remove fields that aren't needed for registration
cat task-definition.json | jq 'del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities, .registeredAt, .registeredBy)' > task-definition-clean.json

# Register new revision
aws ecs register-task-definition \
  --cli-input-json file://task-definition-clean.json \
  --region us-east-1
```

### Update Service to Use New Task Definition:

```bash
aws ecs update-service \
  --cluster claim-forms-staging-Cluster \
  --service claim-forms-staging-Service \
  --task-definition claim-forms-staging:2 \
  --force-new-deployment \
  --region us-east-1
```

**Wait 2-3 minutes for new tasks to start.**

---

## Step 14: Upload Configuration Files to S3

Your app needs `claim_forms.json` and `destinations.json`.

### Upload Config Files:

```bash
cd C:\_rosato_code\reflex-claim-forms

# Create config directory in S3
aws s3 mb s3://reflex-claim-forms-staging/config/

# Upload configuration files
aws s3 cp config/claim_forms.json s3://reflex-claim-forms-staging/config/
aws s3 cp config/destinations.json s3://reflex-claim-forms-staging/config/

# If you have these templates:
aws s3 cp config/templates/claim_forms.template.json s3://reflex-claim-forms-staging/config/templates/
aws s3 cp config/templates/destinations.template.json s3://reflex-claim-forms-staging/config/templates/

# Upload encryption key backup (IMPORTANT!)
aws s3 cp .encryption_key s3://reflex-claim-forms-staging/secrets/ \
  --sse AES256
```

### Modify docker-entrypoint.sh to Sync from S3:

**Edit**: `C:\_rosato_code\reflex-claim-forms\docker\docker-entrypoint.sh`

**Add before the final `exec` line** (around line 80):

```bash
# Sync configuration from S3
if [ -n "$S3_BUCKET_NAME" ]; then
    echo "Syncing configuration from S3..."
    aws s3 sync s3://$S3_BUCKET_NAME/config/ /app/config/ || true
    echo "Configuration sync complete"
fi
```

### Rebuild and Redeploy:

```bash
cd C:\_rosato_code\reflex-claim-forms

# Rebuild Docker image
docker build -f Dockerfile.reflex -t reflex-claim-forms:latest .

# Tag for ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  123456789012.dkr.ecr.us-east-1.amazonaws.com

docker tag reflex-claim-forms:latest \
  123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-claim-forms:staging

# Push to ECR
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-claim-forms:staging

# Force new deployment
aws ecs update-service \
  --cluster claim-forms-staging-Cluster \
  --service claim-forms-staging-Service \
  --force-new-deployment \
  --region us-east-1
```

---

# Part 5: Verification & Testing (10 minutes)

## Step 15: Wait for DNS Propagation

```bash
# Wait 2-3 minutes for Route53 DNS to propagate
sleep 180

# Check DNS resolution
nslookup claim-forms-staging.yourdomain.com

# Should show the ALB address
```

---

## Step 16: Test Health Check

```bash
curl https://claim-forms-staging.yourdomain.com/api/v1/health
```

**Expected response:**
```json
{
  "status": "ok",
  "service": "reflex-claim-forms",
  "version": "1.0.0"
}
```

**If you get an error**, check:
```bash
# View logs
aws logs tail /ecs/claim-forms-staging --follow --region us-east-1
```

---

## Step 17: Test Frontend

Open in browser:
```
https://claim-forms-staging.yourdomain.com
```

**You should see**: Your Reflex claim forms application

---

## Step 18: Verify Database Connection

Check that migrations ran successfully:

```bash
# Connect to RDS (if you have psql installed)
psql "postgresql://claimforms:YOUR_PASSWORD@claim-forms-staging-rds.abc123.us-east-1.rds.amazonaws.com:5432/claim_forms"

# List tables
\dt

# Should show:
# email_templates
# email_audit_log
# claimant_fields
# api_tokens
# token_usage
# config_storage_configs
# config_storage_versions
```

---

## Step 19: Test API Endpoints

```bash
# List forms
curl https://claim-forms-staging.yourdomain.com/api/v1/forms

# Get specific form
curl https://claim-forms-staging.yourdomain.com/api/v1/forms/your-form-id
```

---

# Part 6: Troubleshooting Common Issues

## Issue 1: Container Keeps Restarting

### Check Logs:
```bash
aws logs tail /ecs/claim-forms-staging --follow --region us-east-1
```

### Common Causes:

**Missing ENCRYPTION_KEY:**
```
Error: ENCRYPTION_KEY environment variable not set
```
**Fix**: Add to task definition (Step 13)

**Database Connection Failed:**
```
psycopg2.OperationalError: could not connect to server
```
**Fix**: Check RDS security group allows ECS tasks

**Missing Config Files:**
```
FileNotFoundError: claim_forms.json not found
```
**Fix**: Upload to S3 (Step 14)

---

## Issue 2: Health Check Failing

### Test Locally:
```bash
# Get task ID
aws ecs list-tasks \
  --cluster claim-forms-staging-Cluster \
  --service-name claim-forms-staging-Service \
  --region us-east-1

# Describe task
aws ecs describe-tasks \
  --cluster claim-forms-staging-Cluster \
  --tasks arn:aws:ecs:... \
  --region us-east-1
```

### Check Health Endpoint:
```bash
# Via ALB
curl -I https://claim-forms-staging.yourdomain.com/api/v1/health

# Should return: HTTP/2 200
```

---

## Issue 3: Can't Connect to RDS

### Fix Security Group:
```bash
# Get ECS task security group ID
aws ecs describe-services \
  --cluster claim-forms-staging-Cluster \
  --services claim-forms-staging-Service \
  --region us-east-1 \
  --query 'services[0].networkConfiguration.awsvpcConfiguration.securityGroups[0]'

# Get RDS security group ID
aws rds describe-db-instances \
  --db-instance-identifier claim-forms-staging-rds \
  --region us-east-1 \
  --query 'DBInstances[0].VpcSecurityGroups[0].VpcSecurityGroupId'

# Add inbound rule to RDS security group
aws ec2 authorize-security-group-ingress \
  --group-id sg-rds-xxx \
  --protocol tcp \
  --port 5432 \
  --source-group sg-ecs-xxx \
  --region us-east-1
```

---

## Issue 4: File Uploads Not Working

### Check S3 Permissions:

```bash
# Test S3 access from your local machine
aws s3 ls s3://reflex-claim-forms-staging/

# Upload test file
echo "test" > test.txt
aws s3 cp test.txt s3://reflex-claim-forms-staging/test.txt

# Should succeed
```

### Check IAM Role:

The ECS task execution role needs S3 permissions. Add this policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::reflex-claim-forms-staging",
        "arn:aws:s3:::reflex-claim-forms-staging/*"
      ]
    }
  ]
}
```

---

# Part 7: Ongoing Operations

## Viewing Logs

```bash
# Real-time logs
aws logs tail /ecs/claim-forms-staging --follow --region us-east-1

# Recent logs
aws logs tail /ecs/claim-forms-staging --since 30m --region us-east-1

# Filter for errors
aws logs tail /ecs/claim-forms-staging --filter-pattern "ERROR" --region us-east-1
```

---

## Updating the Application

### Method 1: Full Redeployment
```bash
cd C:\_rosato_code\reflex-claim-forms
./scripts/deploy-staging.sh deploy
```

### Method 2: Force New Deployment (Same Code)
```bash
aws ecs update-service \
  --cluster claim-forms-staging-Cluster \
  --service claim-forms-staging-Service \
  --force-new-deployment \
  --region us-east-1
```

---

## Scaling

### Manual Scaling:
```bash
# Scale to 4 tasks
aws ecs update-service \
  --cluster claim-forms-staging-Cluster \
  --service claim-forms-staging-Service \
  --desired-count 4 \
  --region us-east-1
```

### Auto-scaling is already configured (2-6 tasks based on CPU/memory)

---

## Monitoring

### CloudWatch Dashboard:

Go to: https://console.aws.amazon.com/cloudwatch/home?region=us-east-1#dashboards:

Look for:
- CPU Utilization
- Memory Utilization
- Request Count
- Target Response Time
- Healthy Host Count

### Set Up Alarms:

```bash
# CPU alarm
aws cloudwatch put-metric-alarm \
  --alarm-name claim-forms-staging-cpu-high \
  --alarm-description "Alert when CPU exceeds 80%" \
  --metric-name CPUUtilization \
  --namespace AWS/ECS \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2 \
  --dimensions Name=ClusterName,Value=claim-forms-staging-Cluster \
                Name=ServiceName,Value=claim-forms-staging-Service
```

---

## Backup Strategy

### Database Backups:

RDS automatically creates daily snapshots. Configure retention:

```bash
aws rds modify-db-instance \
  --db-instance-identifier claim-forms-staging-rds \
  --backup-retention-period 7 \
  --region us-east-1
```

### Config File Backups:

```bash
# Sync S3 to local backup
aws s3 sync s3://reflex-claim-forms-staging/config/ ./backups/config/
```

---

# Cost Summary

Your staging environment will cost approximately:

| Service | Configuration | Monthly Cost |
|---------|---------------|--------------|
| **ECS Fargate** | 2 tasks, 0.5 vCPU, 1 GB | ~$30 |
| **RDS PostgreSQL** | db.t3.micro | ~$15 |
| **ElastiCache Redis** | cache.t3.micro | ~$15 |
| **Application Load Balancer** | Standard ALB | ~$16 |
| **NAT Gateway** | Single AZ | ~$32 |
| **S3 Storage** | 10 GB + requests | ~$1 |
| **Data Transfer** | Varies | ~$5-10 |
| **CloudWatch Logs** | 5 GB/month | ~$2.50 |
| **Total** | | **~$116.50/month** |

---

# Quick Reference Commands

```bash
# Deploy
./scripts/deploy-staging.sh deploy

# View logs
aws logs tail /ecs/claim-forms-staging --follow

# Restart service
aws ecs update-service \
  --cluster claim-forms-staging-Cluster \
  --service claim-forms-staging-Service \
  --force-new-deployment

# Check status
aws ecs describe-services \
  --cluster claim-forms-staging-Cluster \
  --services claim-forms-staging-Service

# Delete everything
./scripts/deploy-staging.sh delete
```

---

# Success Checklist

- [ ] All files copied from deployment system
- [ ] Dockerfile.reflex created (symlink or copy)
- [ ] ecs-reflex-staging.yaml modified for port 8009
- [ ] .env.staging created with encryption key
- [ ] S3 bucket created and configured
- [ ] SSL certificate requested and validated
- [ ] Deployment script run successfully
- [ ] Task definition updated with environment variables
- [ ] Config files uploaded to S3
- [ ] Health check returns 200 OK
- [ ] Frontend loads in browser
- [ ] Database migrations completed
- [ ] API endpoints responding
- [ ] File uploads working

---

# Support Resources

- **CloudFormation Console**: https://console.aws.amazon.com/cloudformation/
- **ECS Console**: https://console.aws.amazon.com/ecs/
- **CloudWatch Logs**: https://console.aws.amazon.com/cloudwatch/
- **RDS Console**: https://console.aws.amazon.com/rds/

For issues, check:
1. CloudWatch Logs first
2. ECS Task status
3. RDS connectivity
4. Security group rules

---

**You're all set!** Your reflex-claim-forms application should now be running on AWS staging. 🎉
