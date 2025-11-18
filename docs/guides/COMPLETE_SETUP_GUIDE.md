## Complete Reflex Multi-App Deployment Guide
# Production-Ready Setup with HTTPS, Custom Domains, and CI/CD

This guide covers everything you need to deploy a Reflex multi-application platform on AWS with HTTPS, custom domains, reverse proxy, and automated CI/CD.

---

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Local Development Setup](#local-development-setup)
4. [SSL Certificate Setup](#ssl-certificate-setup)
5. [AWS Deployment](#aws-deployment)
6. [Custom Domain Configuration](#custom-domain-configuration)
7. [CI/CD Pipeline Setup](#cicd-pipeline-setup)
8. [Reverse Proxy (Optional)](#reverse-proxy)
9. [Monitoring and Maintenance](#monitoring-and-maintenance)
10. [Troubleshooting](#troubleshooting)

---

## Overview

### Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Internet Users                          │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│  Route53 DNS                                                │
│  - app.yourdomain.com → ALB                                 │
│  - dashboard.yourdomain.com → ALB                           │
│  - analytics.yourdomain.com → ALB                           │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│  Application Load Balancer (HTTPS)                          │
│  - SSL/TLS Termination (ACM Certificate)                    │
│  - HTTP → HTTPS Redirect                                    │
│  - WebSocket Support                                        │
│  - Sticky Sessions                                          │
└──────────────────────┬──────────────────────────────────────┘
                       │
          ┌────────────┴────────────┐
          │                         │
┌─────────▼────────┐      ┌────────▼─────────┐
│  ECS Task 1      │      │  ECS Task 2      │
│  Reflex App      │      │  Reflex App      │
│  - Dashboard     │      │  - Dashboard     │
│  - Analytics     │      │  - Analytics     │
│  - Settings      │      │  - Settings      │
└─────────┬────────┘      └────────┬─────────┘
          │                         │
          └────────────┬────────────┘
                       │
      ┌────────────────┼────────────────┐
      │                │                │
┌─────▼──────┐  ┌─────▼──────┐  ┌─────▼─────────┐
│ ElastiCache│  │ RDS        │  │ Secrets       │
│ Redis      │  │ PostgreSQL │  │ Manager       │
│ (Sessions) │  │ (Database) │  │ (Credentials) │
└────────────┘  └────────────┘  └───────────────┘
```

### Key Features

✅ **Multi-App Architecture** - Run multiple Reflex apps in one deployment
✅ **HTTPS Everywhere** - Automatic SSL/TLS with AWS ACM
✅ **Custom Domains** - Support for multiple subdomains
✅ **Auto-Scaling** - CPU and memory-based scaling
✅ **CI/CD Pipeline** - Automated GitHub Actions deployment
✅ **High Availability** - Multi-AZ deployment
✅ **Session Persistence** - Redis-backed sessions
✅ **Production Database** - RDS PostgreSQL
✅ **Reverse Proxy Ready** - Optional Nginx configuration

---

## Prerequisites

### Required Tools

```bash
# AWS CLI
aws --version  # Should be 2.x+

# Docker
docker --version  # Should be 20.x+

# Git
git --version

# Optional: jq for JSON parsing
jq --version
```

### AWS Account Setup

1. **Create AWS Account** (if you don't have one)
2. **Create IAM User** with permissions:
   - AmazonEC2ContainerRegistryFullAccess
   - AmazonECS_FullAccess
   - AmazonRDSFullAccess
   - ElastiCacheFullAccess
   - CloudFormationFullAccess
   - Route53FullAccess (if using custom domains)
   - CertificateManager (if using HTTPS)

3. **Configure AWS CLI**:
```bash
aws configure
# Enter: Access Key ID, Secret Access Key, Region (us-east-1), Output (json)
```

### Domain Name (Optional)

If using custom domains:
- Purchase domain from Route53 or external provider
- Have access to DNS management

---

## Local Development Setup

### Step 1: Clone and Setup Project

```bash
# Navigate to your project
cd your-reflex-project

# Copy environment example
cp .env.example .env

# Edit .env with your values
# Required: DATABASE_URL, REDIS_URL, SECRET_KEY
```

### Step 2: Start Development Environment

**Option A: Using Docker Compose (Recommended)**

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f reflex-app

# Access services:
# - Reflex App: http://localhost:8000
# - PostgreSQL: localhost:5432
# - Redis: localhost:6379
```

**Option B: Using Helper Script**

```bash
chmod +x scripts/local-dev.sh
./scripts/local-dev.sh
# Interactive menu with options
```

### Step 3: Verify Local Setup

```bash
# Test health endpoint
curl http://localhost:8000/health

# Test main page
curl http://localhost:8000/

# Test database connection
docker-compose exec postgres psql -U reflex -d reflex -c "SELECT 1"

# Test Redis connection
docker-compose exec redis redis-cli ping
```

---

## SSL Certificate Setup

### Option 1: AWS Certificate Manager (Recommended)

**Step 1: Request Certificate**

```bash
# Using automated script
chmod +x scripts/setup-ssl.sh
./scripts/setup-ssl.sh
```

Or manually:

```bash
aws acm request-certificate \
  --domain-name yourdomain.com \
  --subject-alternative-names *.yourdomain.com \
  --validation-method DNS \
  --region us-east-1
```

**Step 2: Validate Certificate**

1. Go to AWS Console → Certificate Manager
2. Find your certificate
3. Click "Create records in Route53" (if using Route53)
4. Or manually add CNAME records to your DNS provider

**Step 3: Wait for Validation**

```bash
# Check status
aws acm describe-certificate \
  --certificate-arn arn:aws:acm:... \
  --query 'Certificate.Status'

# Wait for "ISSUED" status
```

**Step 4: Note Certificate ARN**

```bash
# Add to .env file
CERTIFICATE_ARN=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx
```

### Option 2: Let's Encrypt (Self-Managed)

If you want to manage certificates yourself (not recommended for production):

```bash
# Use certbot with Nginx
# See nginx-reverse-proxy.conf for configuration
```

---

## AWS Deployment

### Step 1: Prepare Environment Variables

Edit `.env` file:

```bash
# AWS Configuration
AWS_REGION=us-east-1
AWS_ACCOUNT_ID=123456789012

# ECR Repository
ECR_REPOSITORY=reflex-app

# Stack Configuration
STACK_NAME=reflex-production

# Database
DB_PASSWORD=SuperSecurePassword123!

# HTTPS (Optional)
CERTIFICATE_ARN=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx

# Custom Domain (Optional)
DOMAIN_NAME=yourdomain.com
HOSTED_ZONE_ID=Z1234567890ABC

# Scaling
DESIRED_COUNT=2
MIN_CAPACITY=2
MAX_CAPACITY=10
```

### Step 2: Deploy Using Automated Script

```bash
# Make script executable
chmod +x scripts/deploy.sh

# Run deployment
./scripts/deploy.sh

# The script will:
# 1. Check prerequisites
# 2. Create ECR repository
# 3. Build Docker image
# 4. Push to ECR
# 5. Deploy CloudFormation stack
# 6. Run smoke tests
```

### Step 3: Manual Deployment (Alternative)

If you prefer manual control:

```bash
# 1. Create ECR repository
aws ecr create-repository \
  --repository-name reflex-app \
  --region us-east-1

# 2. Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  123456789012.dkr.ecr.us-east-1.amazonaws.com

# 3. Build image
docker build -f Dockerfile.reflex \
  -t 123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:latest .

# 4. Push image
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:latest

# 5. Deploy CloudFormation
aws cloudformation create-stack \
  --stack-name reflex-production \
  --template-body file://ecs-reflex-multi-domain.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:latest \
    ParameterKey=DBPassword,ParameterValue=YourSecurePassword123! \
    ParameterKey=CertificateArn,ParameterValue=arn:aws:acm:... \
    ParameterKey=BaseDomain,ParameterValue=yourdomain.com \
    ParameterKey=HostedZoneId,ParameterValue=Z1234567890ABC \
  --capabilities CAPABILITY_IAM \
  --region us-east-1

# 6. Wait for completion (10-15 minutes)
aws cloudformation wait stack-create-complete \
  --stack-name reflex-production \
  --region us-east-1

# 7. Get outputs
aws cloudformation describe-stacks \
  --stack-name reflex-production \
  --query 'Stacks[0].Outputs'
```

### Step 4: Verify Deployment

```bash
# Get load balancer URL
ALB_URL=$(aws cloudformation describe-stacks \
  --stack-name reflex-production \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerURL`].OutputValue' \
  --output text)

# Test health endpoint
curl $ALB_URL/health

# Expected: {"status":"healthy","version":"1.0.0"}
```

---

## Custom Domain Configuration

### Do I Need Custom Domains?

**No, you don't need custom domains to run Reflex!**

The AWS Application Load Balancer already provides HTTPS support. Custom domains just make your URLs prettier:

- ❌ **Without custom domain**: `https://my-alb-123456.us-east-1.elb.amazonaws.com`
- ✅ **With custom domain**: `https://app.yourdomain.com`

### Setting Up Custom Domains

The CloudFormation template supports multiple subdomains:

- `app.yourdomain.com` - Main application
- `dashboard.yourdomain.com` - Dashboard app
- `analytics.yourdomain.com` - Analytics app

**Step 1: Get Hosted Zone ID**

If using Route53:

```bash
aws route53 list-hosted-zones \
  --query 'HostedZones[?Name==`yourdomain.com.`].Id' \
  --output text

# Example output: /hostedzone/Z1234567890ABC
# Use: Z1234567890ABC
```

**Step 2: Deploy with Custom Domains**

Add to your CloudFormation parameters:

```bash
--parameters \
  ParameterKey=BaseDomain,ParameterValue=yourdomain.com \
  ParameterKey=HostedZoneId,ParameterValue=Z1234567890ABC \
  ParameterKey=AppSubdomain,ParameterValue=app \
  ParameterKey=DashboardSubdomain,ParameterValue=dashboard \
  ParameterKey=AnalyticsSubdomain,ParameterValue=analytics
```

**Step 3: Verify DNS Records**

```bash
# Check that Route53 records were created
aws route53 list-resource-record-sets \
  --hosted-zone-id Z1234567890ABC \
  --query 'ResourceRecordSets[?Type==`A`]'

# Test DNS resolution
nslookup app.yourdomain.com
nslookup dashboard.yourdomain.com
```

**Step 4: Test Your Domains**

```bash
curl https://app.yourdomain.com/health
curl https://dashboard.yourdomain.com/
curl https://analytics.yourdomain.com/
```

---

## Reverse Proxy

### Do I Need a Reverse Proxy?

**No, you don't need Nginx or a separate reverse proxy!**

The AWS Application Load Balancer already acts as a reverse proxy with:
- ✅ HTTPS termination
- ✅ WebSocket support
- ✅ Load balancing
- ✅ Health checks
- ✅ Sticky sessions

### When to Use Nginx Reverse Proxy

Use Nginx if you need:
- Advanced rate limiting
- Custom caching policies
- Request/response transformation
- More granular routing rules
- On-premises deployment

### Adding Nginx (Optional)

If you want to add Nginx in front of your Reflex app:

**Step 1: Update docker-compose.yml**

The provided `docker-compose.yml` already includes Nginx service (commented out).

**Step 2: Configure Nginx**

Use the provided `nginx-reverse-proxy.conf`:

```bash
# Copy nginx config
cp nginx-reverse-proxy.conf nginx.conf

# Update domain names in nginx.conf
sed -i 's/yourdomain.com/your-actual-domain.com/g' nginx.conf
```

**Step 3: Add SSL Certificates**

```bash
# Create SSL directory
mkdir -p ssl

# Add your SSL certificates
cp /path/to/cert.pem ssl/
cp /path/to/key.pem ssl/
```

**Step 4: Start with Nginx**

```bash
docker-compose up -d nginx
```

### Nginx with AWS ECS

To use Nginx in ECS, create a separate task definition:

1. Build Nginx image with your config
2. Deploy as sidecar container
3. Update ALB target to Nginx port

(Advanced configuration - not required for most users)

---

## CI/CD Pipeline Setup

### GitHub Actions Workflow

The provided `.github/workflows/deploy.yml` automatically deploys on every push to main.

**Step 1: Set up GitHub Secrets**

Go to your GitHub repository → Settings → Secrets and variables → Actions

Add these secrets:

```
AWS_ACCESS_KEY_ID=AKIA...
AWS_SECRET_ACCESS_KEY=...
DB_PASSWORD=YourSecurePassword123!
CERTIFICATE_ARN=arn:aws:acm:... (optional)
DOMAIN_NAME=yourdomain.com (optional)
HOSTED_ZONE_ID=Z1234567890ABC (optional)
```

**Step 2: Customize Workflow**

Edit `.github/workflows/deploy.yml` and update:

```yaml
env:
  AWS_REGION: us-east-1  # Your region
  ECR_REPOSITORY: reflex-app  # Your ECR repo name
  ECS_CLUSTER: reflex-production-Cluster  # Your cluster name
  ECS_SERVICE: reflex-production-reflex-service  # Your service name
```

**Step 3: Enable Workflow**

```bash
# Commit and push
git add .github/workflows/deploy.yml
git commit -m "Add CI/CD pipeline"
git push origin main

# Check Actions tab in GitHub
# The workflow will automatically run
```

**Step 4: Manual Deployment**

You can also trigger manually:

1. Go to GitHub → Actions
2. Select "Deploy Reflex to AWS ECS"
3. Click "Run workflow"
4. Select environment (development/staging/production)

### Deployment Workflow

```
1. Push to GitHub
   ↓
2. Run Tests
   ↓
3. Build Docker Image
   ↓
4. Push to ECR
   ↓
5. Deploy to ECS
   ↓
6. Wait for Stability
   ↓
7. Run Smoke Tests
   ↓
8. Notify (Slack/Email)
```

---

## Monitoring and Maintenance

### CloudWatch Logs

```bash
# View ECS logs
aws logs tail /ecs/reflex-production --follow

# View specific time range
aws logs tail /ecs/reflex-production \
  --since 1h \
  --format short

# Search for errors
aws logs tail /ecs/reflex-production \
  --filter-pattern "ERROR"
```

### CloudWatch Metrics

Key metrics to monitor:

- **CPUUtilization** - Should stay below 70%
- **MemoryUtilization** - Should stay below 70%
- **TargetResponseTime** - Monitor latency
- **HealthyHostCount** - Should match desired count
- **RequestCount** - Traffic volume

### Setting Up Alarms

```bash
# CPU alarm
aws cloudwatch put-metric-alarm \
  --alarm-name reflex-high-cpu \
  --alarm-description "Alert when CPU exceeds 80%" \
  --metric-name CPUUtilization \
  --namespace AWS/ECS \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --dimensions \
    Name=ServiceName,Value=reflex-production-reflex-service \
    Name=ClusterName,Value=reflex-production-Cluster \
  --evaluation-periods 2

# Memory alarm
aws cloudwatch put-metric-alarm \
  --alarm-name reflex-high-memory \
  --alarm-description "Alert when memory exceeds 80%" \
  --metric-name MemoryUtilization \
  --namespace AWS/ECS \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --dimensions \
    Name=ServiceName,Value=reflex-production-reflex-service \
    Name=ClusterName,Value=reflex-production-Cluster \
  --evaluation-periods 2
```

### Database Backups

RDS automated backups are enabled (7-day retention):

```bash
# Create manual snapshot
aws rds create-db-snapshot \
  --db-instance-identifier reflex-production-postgres \
  --db-snapshot-identifier reflex-backup-$(date +%Y%m%d)

# List snapshots
aws rds describe-db-snapshots \
  --db-instance-identifier reflex-production-postgres

# Restore from snapshot
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier reflex-restored \
  --db-snapshot-identifier reflex-backup-20240115
```

### Updating Your Application

```bash
# Option 1: Push to GitHub (triggers CI/CD)
git push origin main

# Option 2: Manual update
./scripts/deploy.sh

# Option 3: Force new deployment (same image)
aws ecs update-service \
  --cluster reflex-production-Cluster \
  --service reflex-production-reflex-service \
  --force-new-deployment
```

---

## Troubleshooting

### Container Won't Start

**Check ECS service events:**

```bash
aws ecs describe-services \
  --cluster reflex-production-Cluster \
  --services reflex-production-reflex-service \
  --query 'services[0].events[0:5]'
```

**Check container logs:**

```bash
aws logs tail /ecs/reflex-production --follow
```

**Common issues:**
- Image not found → Check ECR repository
- Health check failing → Verify /health endpoint works
- Out of memory → Increase task memory
- Port binding → Check containerPort matches

### HTTPS Not Working

**Check certificate:**

```bash
aws acm describe-certificate \
  --certificate-arn arn:aws:acm:... \
  --query 'Certificate.Status'

# Should be "ISSUED"
```

**Check ALB listener:**

```bash
aws elbv2 describe-listeners \
  --load-balancer-arn arn:aws:elasticloadbalancing:... \
  --query 'Listeners[?Port==`443`]'
```

**Test SSL:**

```bash
curl -I https://yourdomain.com
# Should return 200 OK with HTTPS
```

### Database Connection Issues

**Check security groups:**

```bash
# RDS security group should allow traffic from ECS tasks
aws ec2 describe-security-groups \
  --group-ids sg-xxxxx \
  --query 'SecurityGroups[0].IpPermissions'
```

**Test connection from ECS task:**

```bash
# Get task ARN
TASK_ARN=$(aws ecs list-tasks \
  --cluster reflex-production-Cluster \
  --service-name reflex-production-reflex-service \
  --query 'taskArns[0]' \
  --output text)

# Execute command in task
aws ecs execute-command \
  --cluster reflex-production-Cluster \
  --task $TASK_ARN \
  --container reflex-app \
  --interactive \
  --command "psql -h <db-endpoint> -U reflexadmin -d reflexdb"
```

### Performance Issues

**Check metrics:**

```bash
# CPU utilization
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions \
    Name=ServiceName,Value=reflex-production-reflex-service \
    Name=ClusterName,Value=reflex-production-Cluster \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-02T00:00:00Z \
  --period 3600 \
  --statistics Average

# Memory utilization
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name MemoryUtilization \
  --dimensions \
    Name=ServiceName,Value=reflex-production-reflex-service \
    Name=ClusterName,Value=reflex-production-Cluster \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-01T00:00:00Z \
  --period 3600 \
  --statistics Average
```

**Scale up resources:**

```bash
# Increase task CPU/Memory
# Update CloudFormation with larger values:
# Cpu: '1024' (1 vCPU)
# Memory: '2048' (2 GB)

# Increase task count
aws ecs update-service \
  --cluster reflex-production-Cluster \
  --service reflex-production-reflex-service \
  --desired-count 4
```

### Rollback Failed Deployment

```bash
# Using script
./scripts/deploy.sh --rollback

# Or manually
aws ecs update-service \
  --cluster reflex-production-Cluster \
  --service reflex-production-reflex-service \
  --force-new-deployment
```

---

## Cost Optimization

### Estimated Monthly Costs

**Small Setup (2 tasks):**
- Fargate (2 tasks, 512 CPU, 1GB): ~$30
- RDS db.t3.micro: ~$15
- ElastiCache t3.micro: ~$15
- ALB: ~$16
- NAT Gateway: ~$32
- **Total: ~$108/month**

**Medium Setup (4 tasks):**
- Fargate (4 tasks): ~$60
- RDS db.t3.small: ~$30
- ElastiCache t3.small: ~$30
- ALB: ~$16
- NAT Gateway: ~$32
- **Total: ~$168/month**

### Reduce Costs

1. **Use smaller RDS instance** - db.t4g.micro is cheaper
2. **Remove NAT Gateway** - If apps don't need outbound internet
3. **Use SQLite** - For development (not recommended for production)
4. **Reserved Instances** - Up to 60% savings for RDS
5. **Reduce task count** - Start with 1 task for development

---

## Quick Reference

### Essential Commands

```bash
# Deploy
./scripts/deploy.sh

# View logs
aws logs tail /ecs/reflex-production --follow

# Scale service
aws ecs update-service \
  --cluster reflex-production-Cluster \
  --service reflex-production-reflex-service \
  --desired-count 4

# Get outputs
aws cloudformation describe-stacks \
  --stack-name reflex-production \
  --query 'Stacks[0].Outputs'

# Delete stack
aws cloudformation delete-stack \
  --stack-name reflex-production
```

### Important Files

- `Dockerfile.reflex` - Container image definition
- `docker-compose.yml` - Local development environment
- `ecs-reflex-multi-domain.yaml` - CloudFormation template
- `.github/workflows/deploy.yml` - CI/CD pipeline
- `nginx-reverse-proxy.conf` - Nginx configuration (optional)
- `scripts/deploy.sh` - Automated deployment script

---

## Next Steps

1. ✅ **Test locally** with `docker-compose up`
2. ✅ **Request SSL certificate** (if using HTTPS)
3. ✅ **Deploy to AWS** with `./scripts/deploy.sh`
4. ✅ **Set up custom domains** (optional)
5. ✅ **Enable CI/CD** with GitHub Actions
6. ✅ **Configure monitoring** and alerts
7. ✅ **Set up backups** and disaster recovery

---

## Support

### Resources

- Reflex Documentation: https://reflex.dev/docs
- AWS ECS Documentation: https://docs.aws.amazon.com/ecs
- GitHub Issues: https://github.com/your-org/your-repo/issues

### Common Questions

**Q: Do I need a reverse proxy?**
A: No, AWS ALB handles HTTPS termination and load balancing.

**Q: Do I need custom domains?**
A: No, you can use the ALB DNS name. Custom domains are optional.

**Q: How do I update my app?**
A: Push to GitHub (triggers CI/CD) or run `./scripts/deploy.sh`.

**Q: Can I use SQLite instead of PostgreSQL?**
A: Yes for development, but use PostgreSQL for production.

**Q: How much does this cost?**
A: Starting at ~$108/month for a small production setup.

---

🚀 **You're all set! Your Reflex multi-app platform is production-ready.**
