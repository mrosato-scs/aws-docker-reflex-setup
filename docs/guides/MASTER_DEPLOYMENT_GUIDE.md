# Reflex AWS Deployment - Complete Master Guide

The ultimate guide to deploying Reflex multi-app platforms on AWS with Development, Staging, and Production environments, Blue/Green deployments, HTTPS, custom domains, and full CI/CD automation.

---

## 📚 Table of Contents

1. [Quick Start](#quick-start)
2. [Architecture Overview](#architecture-overview)
3. [Prerequisites](#prerequisites)
4. [Environment Strategy](#environment-strategy)
5. [Local Development](#local-development)
6. [Development Environment](#development-environment)
7. [Staging Environment](#staging-environment)
8. [Production Environment](#production-environment)
9. [Blue/Green Deployments](#bluegreen-deployments)
10. [Multi-App Routing](#multi-app-routing)
11. [HTTPS & SSL Setup](#https--ssl-setup)
12. [Custom Domain Configuration](#custom-domain-configuration)
13. [CI/CD Pipeline](#cicd-pipeline)
14. [Reverse Proxy (Optional)](#reverse-proxy-optional)
15. [Monitoring & Logging](#monitoring--logging)
16. [Cost Optimization](#cost-optimization)
17. [Troubleshooting](#troubleshooting)
18. [Best Practices](#best-practices)

---

## Quick Start

### 5-Minute Development Setup

```bash
# 1. Clone/navigate to your project
cd your-reflex-project

# 2. Start local development
docker-compose up -d

# 3. Access your app
open http://localhost:8000
```

### Deploy to AWS (30 minutes)

```bash
# 1. Setup environment
cp .env.example .env
# Edit .env with your AWS credentials

# 2. Deploy development environment (~$31/month)
aws cloudformation create-stack \
  --stack-name reflex-dev \
  --template-body file://ecs-reflex-development.yaml \
  --parameters ParameterKey=ReflexImage,ParameterValue=<your-image> \
  --capabilities CAPABILITY_IAM

# 3. Deploy staging with HTTPS (~$113/month)
cp .env.staging.example .env.staging
# Edit .env.staging
chmod +x scripts/deploy-staging.sh
./scripts/deploy-staging.sh deploy

# 4. Deploy production with Blue/Green (~$108/month)
chmod +x scripts/deploy.sh
./scripts/deploy.sh
```

---

## Architecture Overview

### Multi-Environment Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    DEVELOPMENT                          │
│  - Cost: ~$31/month                                     │
│  - Purpose: Feature development                         │
│  - Features: Container DB, No NAT, HTTP only            │
└─────────────────────────────────────────────────────────┘
                          │
                          ▼ Push to develop
┌─────────────────────────────────────────────────────────┐
│                     STAGING                             │
│  - Cost: ~$113/month                                    │
│  - Purpose: QA, Integration testing                     │
│  - Features: HTTPS, Custom Domain, NAT Gateway          │
│  - URL: https://staging.yourdomain.com                  │
└─────────────────────────────────────────────────────────┘
                          │
                          ▼ Merge to main
┌─────────────────────────────────────────────────────────┐
│                   PRODUCTION                            │
│  - Cost: ~$108/month                                    │
│  - Purpose: Live production traffic                     │
│  - Features: Blue/Green, Auto-scaling, Monitoring       │
│  - URL: https://yourdomain.com                          │
└─────────────────────────────────────────────────────────┘
```

### Application Architecture

```
┌──────────────────────────────────────────────────────┐
│  Internet Users                                      │
└────────────────┬─────────────────────────────────────┘
                 │
┌────────────────▼─────────────────────────────────────┐
│  Route53 DNS                                         │
│  - staging.yourdomain.com → Staging ALB              │
│  - yourdomain.com → Production ALB                   │
└────────────────┬─────────────────────────────────────┘
                 │
┌────────────────▼─────────────────────────────────────┐
│  Application Load Balancer (HTTPS)                   │
│  - SSL/TLS Termination                               │
│  - HTTP → HTTPS Redirect                             │
│  - WebSocket Support                                 │
│  - Sticky Sessions                                   │
└────────────────┬─────────────────────────────────────┘
                 │
        ┌────────┴────────┐
        │                 │
┌───────▼──────┐   ┌─────▼────────┐
│  ECS Task 1  │   │  ECS Task 2  │
│  Reflex App  │   │  Reflex App  │
│  - Dashboard │   │  - Dashboard │
│  - Analytics │   │  - Analytics │
│  - Settings  │   │  - Settings  │
└───────┬──────┘   └─────┬────────┘
        │                 │
        └────────┬────────┘
                 │
    ┌────────────┼────────────┐
    │            │            │
┌───▼─────┐ ┌───▼──────┐ ┌──▼──────┐
│ Redis   │ │ RDS      │ │ Secrets │
│ Cache   │ │ Postgres │ │ Manager │
└─────────┘ └──────────┘ └─────────┘
```

---

## Prerequisites

### Required Tools

```bash
# AWS CLI (v2.x+)
aws --version

# Docker (v20.x+)
docker --version

# Git
git --version

# Optional: jq for JSON parsing
jq --version

# Optional: Python 3.11+ for local development
python --version
```

### AWS Account Setup

1. **Create AWS Account** or use existing
2. **Create IAM User** with permissions:
   - AmazonEC2ContainerRegistryFullAccess
   - AmazonECS_FullAccess
   - AmazonRDSFullAccess
   - ElastiCacheFullAccess
   - CloudFormationFullAccess
   - AWSCertificateManagerFullAccess
   - Route53FullAccess

3. **Configure AWS CLI**:
```bash
aws configure
# Enter: Access Key ID, Secret Key, Region (us-east-1), Output (json)
```

### Domain Name (Optional)

For custom domains (staging & production):
- Purchase domain from Route53 or external provider
- Have DNS management access
- Create Route53 hosted zone

---

## Environment Strategy

### When to Use Each Environment

| Environment | When to Use | Cost/Month |
|-------------|-------------|------------|
| **Local Development** | Day-to-day coding | $0 |
| **Dev (AWS)** | Cloud testing, shared dev | ~$31 |
| **Staging** | QA, integration testing | ~$113 |
| **Production** | Live user traffic | ~$108 |

### Environment Comparison

| Feature | Development | Staging | Production |
|---------|-------------|---------|------------|
| **HTTPS** | No | Yes ✅ | Yes ✅ |
| **Custom Domain** | No | Yes ✅ | Yes ✅ |
| **Database** | Container or RDS | RDS | RDS |
| **Cache** | Container or Redis | ElastiCache | ElastiCache |
| **NAT Gateway** | No | Yes ✅ | Yes ✅ |
| **Auto-Scaling** | No | Yes ✅ | Yes ✅ |
| **Deployment** | Rolling | Rolling | Blue/Green |
| **Monitoring** | Basic | Full | Full |
| **Backups** | None | 7 days | 7 days |
| **Tasks** | 1 | 2 | 2-10 |

---

## Local Development

### Using Docker Compose

```bash
# Navigate to project
cd your-reflex-project

# Copy environment file
cp .env.example .env

# Start all services
docker-compose up -d

# View logs
docker-compose logs -f reflex-app

# Access services
# - Reflex: http://localhost:8000
# - PostgreSQL: localhost:5432
# - Redis: localhost:6379

# Stop services
docker-compose down

# Rebuild after changes
docker-compose up -d --build
```

### Using Helper Script

```bash
chmod +x scripts/local-dev.sh
./scripts/local-dev.sh

# Interactive menu with options:
# 1. Start all services
# 2. Stop all services
# 3. View logs
# 4. Rebuild containers
# 5. Run tests
# 6. Access database shell
# 7. Access Redis CLI
# 8. Clean up
```

### Local Testing

```bash
# Test health endpoint
curl http://localhost:8000/health

# Test main page
curl http://localhost:8000/

# Test dashboard
curl http://localhost:8000/dashboard

# Run tests
docker-compose exec reflex-app pytest tests/ -v
```

---

## Development Environment

### Purpose
- Feature development and bug fixing
- Cost-optimized for individual developers
- Disposable (can delete when not in use)

### Features
- **Cost: ~$31/month** (minimal) or ~$93/month (with RDS)
- Container-based PostgreSQL and Redis (optional)
- No NAT Gateway (saves $32/month)
- HTTP only (no SSL required)
- Single task
- No backups

### Deploy Development

```bash
# Minimal cost version
aws cloudformation create-stack \
  --stack-name reflex-dev \
  --template-body file://ecs-reflex-development.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=<your-ecr-image> \
    ParameterKey=UseRDS,ParameterValue=false \
    ParameterKey=UseElastiCache,ParameterValue=false \
    ParameterKey=UseNATGateway,ParameterValue=false \
    ParameterKey=DesiredCount,ParameterValue=1 \
    ParameterKey=DeveloperName,ParameterValue=john \
  --capabilities CAPABILITY_IAM \
  --region us-east-1

# Wait for completion
aws cloudformation wait stack-create-complete \
  --stack-name reflex-dev

# Get URL
aws cloudformation describe-stacks \
  --stack-name reflex-dev \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerURL`].OutputValue' \
  --output text
```

### Development Cost Breakdown

**Minimal (~$31/month):**
```
Fargate (1 task):        ~$15/month
PostgreSQL (container):  $0
Redis (container):       $0
ALB:                     ~$16/month
─────────────────────────────────
TOTAL:                   ~$31/month
```

**With Managed Services (~$93/month):**
```
Fargate (1 task):        ~$15/month
RDS db.t3.micro:         ~$15/month
ElastiCache t3.micro:    ~$15/month
ALB:                     ~$16/month
NAT Gateway:             ~$32/month
─────────────────────────────────
TOTAL:                   ~$93/month
```

### Update Development

```bash
# Simple rolling update
aws ecs update-service \
  --cluster reflex-dev-Cluster \
  --service reflex-dev-reflex-service \
  --force-new-deployment
```

### Delete Development (Save Costs)

```bash
# Delete when not in use
aws cloudformation delete-stack --stack-name reflex-dev

# Recreate when needed
```

---

## Staging Environment

### Purpose
- QA and integration testing
- Production-like environment
- Pre-production validation

### Features
- **Cost: ~$113/month**
- HTTPS with custom domain (staging.yourdomain.com)
- NAT Gateway for security
- Managed RDS and ElastiCache
- Auto-scaling (2-6 tasks)
- CloudWatch monitoring
- 7-day backups

### Prerequisites

1. **SSL Certificate** (ACM):
```bash
aws acm request-certificate \
  --domain-name yourdomain.com \
  --subject-alternative-names *.yourdomain.com \
  --validation-method DNS \
  --region us-east-1
```

2. **Route53 Hosted Zone**:
```bash
# Get hosted zone ID
aws route53 list-hosted-zones \
  --query 'HostedZones[?Name==`yourdomain.com.`].Id' \
  --output text
```

### Deploy Staging

**Option 1: Using Deployment Script (Recommended)**

```bash
# 1. Create environment file
cp .env.staging.example .env.staging

# 2. Edit with your values
nano .env.staging

# Required values:
# AWS_ACCOUNT_ID=123456789012
# CERTIFICATE_ARN=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx
# BASE_DOMAIN=yourdomain.com
# HOSTED_ZONE_ID=Z1234567890ABC

# 3. Deploy
chmod +x scripts/deploy-staging.sh
./scripts/deploy-staging.sh deploy

# The script will:
# - Validate prerequisites
# - Build and push Docker image
# - Deploy CloudFormation stack
# - Configure DNS
# - Run health checks
```

**Option 2: Manual Deployment**

```bash
# Build and push image
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  <account-id>.dkr.ecr.us-east-1.amazonaws.com

docker build -f Dockerfile.reflex -t <account-id>.dkr.ecr.us-east-1.amazonaws.com/reflex-app:staging .
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/reflex-app:staging

# Deploy CloudFormation
aws cloudformation create-stack \
  --stack-name reflex-staging \
  --template-body file://ecs-reflex-staging.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=<ecr-image-uri> \
    ParameterKey=CertificateArn,ParameterValue=<cert-arn> \
    ParameterKey=BaseDomain,ParameterValue=yourdomain.com \
    ParameterKey=StagingSubdomain,ParameterValue=staging \
    ParameterKey=HostedZoneId,ParameterValue=<zone-id> \
    ParameterKey=DBPassword,ParameterValue=StagingPass123! \
  --capabilities CAPABILITY_IAM
```

### Staging Cost Breakdown

```
Fargate (2 tasks, 512 CPU, 1 GB):  ~$30/month
RDS db.t3.micro:                   ~$15/month
ElastiCache t3.micro:              ~$15/month
ALB:                               ~$16/month
NAT Gateway:                       ~$32/month
Data Transfer:                     ~$5/month
────────────────────────────────────────────
TOTAL:                             ~$113/month
```

### Test Staging

```bash
# Using script
./scripts/deploy-staging.sh test

# Manual testing
curl https://staging.yourdomain.com/health
curl https://staging.yourdomain.com/

# Test HTTPS redirect
curl -I http://staging.yourdomain.com/
# Should return 301 redirect
```

---

## Production Environment

### Purpose
- Live production traffic
- Zero-downtime deployments
- High availability

### Features
- **Cost: ~$108/month**
- Blue/Green deployments (zero downtime)
- Automatic rollback on failure
- HTTPS with custom domain
- Auto-scaling (2-10 tasks)
- CloudWatch alarms and monitoring
- Multi-AZ deployment
- 7-day automated backups

### Deploy Production

```bash
# Using deployment script
chmod +x scripts/deploy.sh
./scripts/deploy.sh

# Or manual
aws cloudformation create-stack \
  --stack-name reflex-production \
  --template-body file://ecs-reflex-bluegreen.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=<ecr-image-uri> \
    ParameterKey=DBPassword,ParameterValue=ProductionPass123! \
    ParameterKey=CertificateArn,ParameterValue=<cert-arn> \
    ParameterKey=BaseDomain,ParameterValue=yourdomain.com \
    ParameterKey=HostedZoneId,ParameterValue=<zone-id> \
    ParameterKey=DesiredCount,ParameterValue=2 \
    ParameterKey=TrafficShiftMinutes,ParameterValue=5 \
    ParameterKey=AutoRollbackEnabled,ParameterValue=true \
  --capabilities CAPABILITY_IAM
```

### Production Cost Breakdown

```
Fargate (2 tasks, 512 CPU, 1 GB):  ~$30/month
RDS db.t3.micro:                   ~$15/month
ElastiCache t3.micro:              ~$15/month
ALB:                               ~$16/month
NAT Gateway:                       ~$32/month
────────────────────────────────────────────
TOTAL:                             ~$108/month

Cost optimization opportunities:
- RDS Reserved Instance (1-year): Save ~$72/year
- ElastiCache Reserved Node: Save ~$60/year
- Fargate Savings Plan: Save ~$70/year
Total annual savings: ~$200/year
```

---

## Blue/Green Deployments

### What is Blue/Green?

Blue/Green deployment runs two identical production environments:
- **Blue**: Current production (live traffic)
- **Green**: New version (testing, then gradual traffic shift)

### How It Works

```
Step 1: Initial State
  Production Traffic → Blue (v1.0)
  Green: Empty

Step 2: Deploy to Green
  Production Traffic → Blue (v1.0)
  Green ← v2.0 deployed

Step 3: Test Green
  Test URL (port 8080) → Green (v2.0)
  Production Traffic → Blue (v1.0)

Step 4: Gradual Traffic Shift
  20% Traffic → Green (v2.0)
  80% Traffic → Blue (v1.0)
  ... (over 5 minutes)

Step 5: Complete Cutover
  100% Traffic → Green (v2.0)
  Blue: Standby

Step 6: Terminate Blue
  Production Traffic → Green (v2.0)
  Blue: Terminated
  (Green becomes new Blue for next deployment)
```

### Benefits

✅ **Zero Downtime** - Gradual traffic shift
✅ **Safe Testing** - Test Green on port 8080 before production
✅ **Instant Rollback** - Just redirect traffic back
✅ **Automatic Rollback** - CloudWatch alarms trigger rollback
✅ **Canary Testing** - Catch issues with 20% of traffic

### Deploy with Blue/Green

**Method 1: GitHub Actions (Recommended)**

```bash
# Just push to main
git push origin main

# GitHub Actions automatically:
# 1. Runs tests
# 2. Builds Docker image
# 3. Pushes to ECR
# 4. Creates Blue/Green deployment
# 5. Monitors progress
# 6. Runs smoke tests
# 7. Sends notifications
```

**Method 2: Deployment Script**

```bash
chmod +x scripts/bluegreen-deploy.sh

# Deploy new version
./scripts/bluegreen-deploy.sh deploy \
  123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:v2.0

# Monitor deployment
./scripts/bluegreen-deploy.sh status

# Test green environment
./scripts/bluegreen-deploy.sh test

# Stop deployment (triggers rollback)
./scripts/bluegreen-deploy.sh stop
```

**Method 3: Manual**

See ENVIRONMENTS_GUIDE.md for detailed manual steps.

### Traffic Shift Configuration

```yaml
# Default: Linear shift over 5 minutes
TrafficShiftMinutes: 5         # Duration
TrafficShiftPercentage: 20     # % per interval

# Timeline:
# 0min: 0% Green
# 1min: 20% Green
# 2min: 40% Green
# 3min: 60% Green
# 4min: 80% Green
# 5min: 100% Green

# Canary (slower, safer):
TrafficShiftMinutes: 10
TrafficShiftPercentage: 10

# Fast (riskier):
TrafficShiftMinutes: 2
TrafficShiftPercentage: 50
```

### Automatic Rollback

Rollback triggers:
- 5xx errors > 10 in 2 minutes
- Unhealthy targets detected
- Manual stop command
- CloudWatch alarm breach

---

## Multi-App Routing

### Architecture

Single deployment running multiple Reflex apps with shared components:

```
Main App (main.py)
├── Shared Layout
│   ├── Navbar (global)
│   └── Sidebar (app switcher)
├── Dashboard App (/dashboard)
├── Analytics App (/analytics)
└── Settings App (/settings)

Shared State (Redis)
└── AuthState (cross-app sessions)
```

### Example Structure

```python
# main.py
import reflex as rx
from apps.dashboard.dashboard import app as dashboard_app
from apps.analytics.analytics import app as analytics_app
from apps.settings.settings import app as settings_app
from shared.components.navbar import navbar
from shared.state.auth_state import AuthState

# Main landing page
def index():
    return rx.container(
        rx.heading("Choose Your App"),
        rx.grid(
            rx.link(rx.button("Dashboard"), href="/dashboard"),
            rx.link(rx.button("Analytics"), href="/analytics"),
            rx.link(rx.button("Settings"), href="/settings"),
        )
    )

# Create main app
app = rx.App()
app.add_page(index, route="/")
app.add_page(dashboard_app, route="/dashboard")
app.add_page(analytics_app, route="/analytics")
app.add_page(settings_app, route="/settings")
```

### Shared State with Redis

```python
# shared/state/auth_state.py
import reflex as rx
import redis

class AuthState(rx.State):
    """Global auth state shared across all apps"""

    username: str = "Guest"
    is_authenticated: bool = False

    @property
    def redis_client(self):
        return redis.from_url(os.getenv("REDIS_URL"))

    def login(self, username: str, password: str):
        # Authenticate user
        self.username = username
        self.is_authenticated = True

        # Store in Redis for cross-container persistence
        self.redis_client.hset(
            f"session:{username}",
            mapping={"username": username, "auth": "true"}
        )
```

### Subdomain Routing (Optional)

Route different apps to different subdomains:

```
app.yourdomain.com → Main app
dashboard.yourdomain.com → Dashboard
analytics.yourdomain.com → Analytics
```

Configure in CloudFormation with multiple Route53 records.

---

## HTTPS & SSL Setup

### Using AWS Certificate Manager (ACM)

**Step 1: Request Certificate**

```bash
# Request wildcard certificate
aws acm request-certificate \
  --domain-name yourdomain.com \
  --subject-alternative-names *.yourdomain.com \
  --validation-method DNS \
  --region us-east-1

# Or use helper script
chmod +x scripts/setup-ssl.sh
./scripts/setup-ssl.sh
```

**Step 2: Validate Certificate**

```bash
# Get validation records
aws acm describe-certificate \
  --certificate-arn arn:aws:acm:... \
  --query 'Certificate.DomainValidationOptions'

# Add CNAME records to your DNS
# Or if using Route53, click "Create records" in ACM console
```

**Step 3: Wait for Validation**

```bash
# Check status
aws acm describe-certificate \
  --certificate-arn arn:aws:acm:... \
  --query 'Certificate.Status'

# Wait for "ISSUED" status (usually 5-30 minutes)
```

**Step 4: Use in Deployment**

```bash
# Add to .env file
CERTIFICATE_ARN=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx

# CloudFormation will automatically:
# - Enable HTTPS on port 443
# - Redirect HTTP (80) to HTTPS
# - Use TLS 1.3 with modern ciphers
```

### SSL/TLS Features

✅ **TLS 1.3 Support** - Latest protocol
✅ **HTTP → HTTPS Redirect** - Automatic 301 redirects
✅ **Modern Ciphers** - Secure cipher suites only
✅ **Perfect Forward Secrecy** - Enhanced security
✅ **OCSP Stapling** - Fast certificate validation
✅ **Wildcard Support** - *.yourdomain.com

### Certificate Renewal

ACM certificates auto-renew:
- Automatic renewal 60 days before expiration
- Email notifications sent
- No action required from you

---

## Custom Domain Configuration

### Do You Need Custom Domains?

**No!** AWS ALB provides a DNS name that works out of the box:
```
Without custom domain:
https://reflex-prod-alb-123456789.us-east-1.elb.amazonaws.com

With custom domain:
https://yourdomain.com
```

Custom domains are optional but recommended for production.

### Setup Custom Domain

**Step 1: Get Hosted Zone ID**

```bash
# If using Route53
aws route53 list-hosted-zones \
  --query 'HostedZones[?Name==`yourdomain.com.`].Id' \
  --output text

# Output: /hostedzone/Z1234567890ABC
# Use: Z1234567890ABC
```

**Step 2: Deploy with Custom Domain**

```bash
aws cloudformation create-stack \
  --parameters \
    ParameterKey=BaseDomain,ParameterValue=yourdomain.com \
    ParameterKey=HostedZoneId,ParameterValue=Z1234567890ABC \
    ...
```

**Step 3: Verify DNS**

```bash
# Check Route53 records created
aws route53 list-resource-record-sets \
  --hosted-zone-id Z1234567890ABC \
  --query 'ResourceRecordSets[?Type==`A`]'

# Test DNS resolution
nslookup yourdomain.com
nslookup staging.yourdomain.com

# Wait 5-10 minutes for DNS propagation
```

**Step 4: Test**

```bash
curl https://yourdomain.com/health
curl https://staging.yourdomain.com/health
```

### Multiple Subdomains

The templates support multiple subdomains:

```yaml
# Production
app.yourdomain.com → Main app
dashboard.yourdomain.com → Dashboard
analytics.yourdomain.com → Analytics

# Staging
staging.yourdomain.com → Staging environment

# Development
dev.yourdomain.com → Dev environment (optional)
```

---

## CI/CD Pipeline

### GitHub Actions Workflow

Two workflows provided:

1. **deploy.yml** - Standard deployment (rolling updates)
2. **bluegreen-deploy.yml** - Blue/Green deployment

### Setup GitHub Actions

**Step 1: Add Secrets**

Go to GitHub → Settings → Secrets and variables → Actions:

```
AWS_ACCESS_KEY_ID=AKIA...
AWS_SECRET_ACCESS_KEY=...
DB_PASSWORD=YourSecurePassword123!
CERTIFICATE_ARN=arn:aws:acm:... (optional)
DOMAIN_NAME=yourdomain.com (optional)
HOSTED_ZONE_ID=Z1234567890ABC (optional)
SLACK_WEBHOOK_URL=https://hooks.slack.com/... (optional)
```

**Step 2: Workflow Configuration**

Already configured! Just update these values in the workflow file:

```yaml
# .github/workflows/bluegreen-deploy.yml
env:
  AWS_REGION: us-east-1              # Your region
  ECR_REPOSITORY: reflex-app         # Your ECR repo name
```

**Step 3: Trigger Deployment**

```bash
# Automatic: Push to branch
git push origin develop  # → Deploys to staging
git push origin main     # → Deploys to production

# Manual: GitHub Actions UI
# Go to Actions → Select workflow → Run workflow
```

### Workflow Steps

```
1. Run Tests
   ├── Lint with Ruff
   ├── Run pytest
   └── Upload coverage

2. Build Docker Image
   ├── Login to ECR
   ├── Build with cache
   ├── Tag with git SHA
   └── Push to ECR

3. Deploy (Blue/Green)
   ├── Create new task definition
   ├── Create AppSpec for CodeDeploy
   ├── Start Blue/Green deployment
   ├── Deploy to Green environment
   ├── Test Green on port 8080
   └── Gradually shift traffic

4. Monitor Deployment
   ├── Watch deployment status
   ├── Check CloudWatch alarms
   └── Auto-rollback on failure

5. Smoke Tests
   ├── Test health endpoint
   ├── Test main pages
   └── Test API endpoints

6. Notifications
   ├── Slack notification
   └── GitHub deployment status
```

### Branch Strategy

```
develop branch → Staging environment
main branch → Production environment (Blue/Green)
feature/* → Manual deployment to dev
```

---

## Reverse Proxy (Optional)

### Do You Need Nginx?

**No!** AWS Application Load Balancer provides:
- ✅ HTTPS termination
- ✅ Load balancing
- ✅ WebSocket support (critical for Reflex!)
- ✅ Health checks
- ✅ Sticky sessions
- ✅ SSL/TLS

### When to Use Nginx

Use Nginx only if you need:
- Advanced rate limiting
- Custom caching policies
- Request/response transformation
- Complex routing rules
- On-premises deployment

### Adding Nginx (Optional)

If you want Nginx in front of Reflex:

```bash
# 1. Use provided nginx.conf
cp nginx-reverse-proxy.conf nginx.conf

# 2. Update domain names
sed -i 's/yourdomain.com/your-actual-domain.com/g' nginx.conf

# 3. Add to docker-compose.yml (already included)
docker-compose up -d nginx
```

**Key Nginx Features:**
- WebSocket support (/_event endpoint)
- Rate limiting (10 req/sec general, 20 req/sec API)
- Gzip compression
- Static file caching
- Security headers
- Multiple subdomain routing

---

## Monitoring & Logging

### CloudWatch Logs

```bash
# View ECS logs (all environments)
aws logs tail /ecs/reflex-production --follow
aws logs tail /ecs/reflex-staging --follow
aws logs tail /ecs/reflex-dev --follow

# Filter for errors
aws logs tail /ecs/reflex-production \
  --filter-pattern "ERROR"

# Last hour
aws logs tail /ecs/reflex-production --since 1h

# Specific time range
aws logs tail /ecs/reflex-production \
  --since 2024-01-15T10:00:00 \
  --until 2024-01-15T11:00:00
```

### CloudWatch Metrics

Key metrics to monitor:

**ECS Metrics:**
- CPUUtilization (target: <70%)
- MemoryUtilization (target: <70%)
- RunningTaskCount
- DesiredTaskCount

**ALB Metrics:**
- TargetResponseTime (target: <1s)
- HealthyHostCount (should equal desired count)
- UnHealthyHostCount (should be 0)
- RequestCount
- HTTPCode_Target_5XX_Count (should be low)

**RDS Metrics:**
- DatabaseConnections
- FreeableMemory
- CPUUtilization

### CloudWatch Alarms

The templates create these alarms automatically:

```yaml
# High CPU Alarm
Threshold: 80%
Evaluation Periods: 2
Period: 5 minutes

# High Memory Alarm
Threshold: 80%
Evaluation Periods: 2
Period: 5 minutes

# Slow Response Time
Threshold: 2 seconds
Evaluation Periods: 2
Period: 1 minute

# High Error Rate (Production only)
Threshold: 10 errors
Evaluation Periods: 2
Period: 1 minute
```

### Create Custom Alarms

```bash
# Example: Alert on high request count
aws cloudwatch put-metric-alarm \
  --alarm-name reflex-high-requests \
  --alarm-description "Alert on high request count" \
  --metric-name RequestCount \
  --namespace AWS/ApplicationELB \
  --statistic Sum \
  --period 60 \
  --evaluation-periods 2 \
  --threshold 10000 \
  --comparison-operator GreaterThanThreshold
```

### Container Insights

Enabled by default in staging and production:

- Enhanced container-level metrics
- Performance Monitoring
- Service maps
- Log correlation

Access in CloudWatch → Container Insights

### Custom Dashboards

Create custom dashboards in CloudWatch:

```json
{
  "widgets": [
    {
      "type": "metric",
      "properties": {
        "metrics": [
          ["AWS/ECS", "CPUUtilization", {"stat": "Average"}],
          [".", "MemoryUtilization", {"stat": "Average"}]
        ],
        "period": 300,
        "stat": "Average",
        "region": "us-east-1",
        "title": "ECS Performance"
      }
    }
  ]
}
```

---

## Cost Optimization

### Environment Cost Summary

| Environment | Base Cost | With Optimizations | Savings |
|-------------|-----------|-------------------|---------|
| **Development** | ~$93/month | ~$31/month | $62/month |
| **Staging** | ~$113/month | ~$81/month | $32/month |
| **Production** | ~$108/month | ~$60/month* | $48/month |

*With Reserved Instances and Savings Plans

### Development Optimization

```bash
# Maximum savings (~$31/month):
UseRDS=false              # Container PostgreSQL (save $15)
UseElastiCache=false      # Container Redis (save $15)
UseNATGateway=false       # Public subnets (save $32)
DesiredCount=1            # Single task (save $15)

# Delete when not in use (save $31/month)
aws cloudformation delete-stack --stack-name reflex-dev
```

### Staging Optimization

```bash
# Remove NAT Gateway (save $32/month):
# Run RDS in public subnet (less secure)
UseNATGateway=false

# Scale to 1 task (save $15/month):
DesiredCount=1

# Use smaller instance (save $7/month):
DBInstanceClass=db.t4g.micro
```

### Production Optimization

**Short-term (No upfront cost):**

```bash
# Use smaller RDS instance
DBInstanceClass=db.t4g.micro  # Save $5/month

# Optimize task size
Cpu='256', Memory='512'       # Save $15/month

# Review and optimize desired count
DesiredCount=2                # Start small, scale up if needed
```

**Long-term (Best savings):**

```bash
# 1. RDS Reserved Instance (1-year)
# Save 40% = ~$72/year on RDS

# 2. ElastiCache Reserved Node (1-year)
# Save 35% = ~$60/year on ElastiCache

# 3. Fargate Savings Plan (1-year)
# Save 20% = ~$70/year on Fargate

# Total annual savings: ~$200/year
# No upfront payment required
```

**Purchase Reserved Instances:**

```bash
# RDS Reserved Instance
# AWS Console → RDS → Reserved Instances → Purchase

# ElastiCache Reserved Node
# AWS Console → ElastiCache → Reserved Cache Nodes → Purchase

# Fargate Savings Plan
# AWS Console → AWS Cost Management → Savings Plans → Create
```

### Cost Monitoring

```bash
# View current costs
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-01-31 \
  --granularity MONTHLY \
  --metrics "UnblendedCost" \
  --group-by Type=SERVICE

# Set budget alerts
aws budgets create-budget \
  --account-id 123456789012 \
  --budget file://budget.json
```

### Stop Non-Production When Not Needed

```bash
# Scale dev to zero (keep infrastructure, stop tasks)
aws ecs update-service \
  --cluster reflex-dev-Cluster \
  --service reflex-dev-reflex-service \
  --desired-count 0

# Delete staging on weekends (saves ~$113/month on weekends)
./scripts/deploy-staging.sh delete

# Recreate Monday morning
./scripts/deploy-staging.sh deploy
```

---

## Troubleshooting

### Container Won't Start

**Check ECS Events:**
```bash
aws ecs describe-services \
  --cluster reflex-production-Cluster \
  --services reflex-production-reflex-service \
  --query 'services[0].events[0:10]'
```

**Check Logs:**
```bash
aws logs tail /ecs/reflex-production --follow
```

**Common Issues:**

1. **Image Not Found**
   ```bash
   # Verify image exists in ECR
   aws ecr describe-images \
     --repository-name reflex-app \
     --query 'imageDetails[0:5]'
   ```

2. **Out of Memory**
   ```bash
   # Increase task memory
   Memory: '2048'  # Double from 1024
   ```

3. **Health Check Failing**
   ```bash
   # Test health endpoint locally
   docker run -p 8000:8000 your-image
   curl http://localhost:8000/health
   ```

4. **Port Binding Error**
   ```bash
   # Verify container port matches
   ContainerPort: 8000  # Should match your app
   ```

### HTTPS Not Working

**Check Certificate:**
```bash
aws acm describe-certificate \
  --certificate-arn arn:aws:acm:... \
  --query 'Certificate.Status'
# Should be "ISSUED"
```

**Check ALB Listener:**
```bash
aws elbv2 describe-listeners \
  --load-balancer-arn arn:aws:elasticloadbalancing:... \
  --query 'Listeners[?Port==`443`]'
```

**Test SSL:**
```bash
curl -I https://yourdomain.com
openssl s_client -connect yourdomain.com:443
```

**Common Issues:**

1. **Certificate in Wrong Region**
   - Certificate must be in same region as ALB
   - For us-east-1 ALB, certificate must be in us-east-1

2. **DNS Not Resolving**
   ```bash
   # Check Route53 record
   aws route53 list-resource-record-sets \
     --hosted-zone-id Z1234567890ABC

   # Test DNS
   nslookup yourdomain.com
   dig yourdomain.com
   ```

3. **Mixed Content Warnings**
   - Ensure all assets loaded via HTTPS
   - Check browser console

### Database Connection Issues

**Check Security Groups:**
```bash
aws ec2 describe-security-groups \
  --group-ids sg-xxxxx \
  --query 'SecurityGroups[0].IpPermissions'
```

**Test Connection:**
```bash
# Get DB endpoint
DB_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name reflex-production \
  --query 'Stacks[0].Outputs[?OutputKey==`DatabaseEndpoint`].OutputValue' \
  --output text)

# Test from ECS task (requires ECS Exec)
aws ecs execute-command \
  --cluster reflex-production-Cluster \
  --task <task-arn> \
  --container reflex-app \
  --interactive \
  --command "psql -h $DB_ENDPOINT -U reflexadmin -d reflexdb"
```

**Common Issues:**

1. **Security Group Not Allowing Traffic**
   - Add rule: ECS task SG → RDS SG on port 5432

2. **Wrong Credentials**
   - Check Secrets Manager
   - Verify DATABASE_URL environment variable

3. **Database Not Ready**
   - Wait 5-10 minutes after stack creation
   - Check RDS status

### Blue/Green Deployment Failed

**Check Deployment Status:**
```bash
./scripts/bluegreen-deploy.sh status

# Or manually
aws deploy get-deployment \
  --deployment-id d-XXXXX \
  --query 'deploymentInfo'
```

**Common Issues:**

1. **Green Environment Unhealthy**
   ```bash
   # Test green on port 8080
   ALB_DNS=$(aws elbv2 describe-load-balancers \
     --names reflex-production-ALB \
     --query 'LoadBalancers[0].DNSName' \
     --output text)

   curl http://${ALB_DNS}:8080/health
   ```

2. **CloudWatch Alarm Triggered Rollback**
   ```bash
   # Check alarms
   aws cloudwatch describe-alarms \
     --alarm-names reflex-production-HighErrorRate
   ```

3. **Rollback and Fix**
   ```bash
   # Stop deployment (auto-rollback)
   ./scripts/bluegreen-deploy.sh stop

   # Fix issue
   # Deploy again
   ```

### Performance Issues

**Check Metrics:**
```bash
# CPU utilization
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=reflex-production-reflex-service \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-02T00:00:00Z \
  --period 3600 \
  --statistics Average
```

**Solutions:**

1. **High CPU**
   ```bash
   # Increase task CPU
   Cpu: '1024'  # From 512

   # Or scale out
   DesiredCount: 4  # From 2
   ```

2. **High Memory**
   ```bash
   # Increase task memory
   Memory: '2048'  # From 1024
   ```

3. **Slow Database**
   ```bash
   # Upgrade RDS instance
   DBInstanceClass: db.t3.small  # From db.t3.micro
   ```

4. **Too Many Requests**
   - Enable auto-scaling (already configured)
   - Add CloudFront CDN
   - Implement caching

---

## Best Practices

### Security

1. **Use Secrets Manager** - Never hardcode credentials
2. **Enable Encryption** - RDS, ElastiCache, EBS volumes
3. **Private Subnets** - Run databases in private subnets
4. **Security Groups** - Minimal access (least privilege)
5. **HTTPS Only** - Redirect HTTP to HTTPS
6. **VPC Flow Logs** - Enable for network monitoring
7. **IAM Roles** - Use roles, not access keys
8. **Regular Updates** - Keep dependencies updated

### Deployment

1. **Test Locally First** - Use docker-compose
2. **Dev → Staging → Production** - Progressive deployment
3. **Use Blue/Green** - For zero-downtime production deployments
4. **Monitor Deployments** - Watch metrics during rollout
5. **Gradual Rollout** - 20% traffic increments
6. **Have Rollback Plan** - Know how to rollback quickly
7. **Automated Testing** - Run tests before deploy
8. **Tag Everything** - Use consistent tagging

### Monitoring

1. **CloudWatch Alarms** - Set up for all critical metrics
2. **Log Aggregation** - Centralize logs in CloudWatch
3. **Dashboards** - Create custom dashboards
4. **Alerts** - Set up Slack/email notifications
5. **Regular Reviews** - Weekly metric reviews
6. **Cost Monitoring** - Track spending
7. **Performance Baselines** - Know your normal metrics
8. **Incident Response** - Have runbooks ready

### Cost Management

1. **Right-Sizing** - Start small, scale up
2. **Reserved Instances** - For sustained workloads
3. **Savings Plans** - For Fargate
4. **Delete Unused** - Remove dev/staging when not needed
5. **Cost Alerts** - Set budget alerts
6. **Regular Audits** - Monthly cost reviews
7. **Tagging** - Tag resources for cost allocation
8. **Spot Instances** - For fault-tolerant workloads (EC2)

### Development Workflow

1. **Branch Strategy** - feature/* → develop → main
2. **Code Reviews** - Require PR reviews
3. **Automated Testing** - CI runs tests automatically
4. **Documentation** - Keep docs updated
5. **Environment Parity** - Keep envs similar
6. **Database Migrations** - Use Alembic
7. **Secrets Rotation** - Rotate credentials regularly
8. **Backup Testing** - Test restores regularly

---

## File Reference

### CloudFormation Templates

```
ecs-reflex-development.yaml     # Dev environment (~$31/month)
ecs-reflex-staging.yaml          # Staging with HTTPS (~$113/month)
ecs-reflex-bluegreen.yaml        # Production Blue/Green (~$108/month)
ecs-reflex-multi-domain.yaml     # Multi-domain support
ecs-reflex-cloudformation.yaml   # Basic Fargate setup
ecs-ec2-cloudformation.yaml      # EC2 launch type
```

### Scripts

```
scripts/deploy.sh                # Standard deployment
scripts/deploy-staging.sh        # Staging deployment
scripts/bluegreen-deploy.sh      # Blue/Green deployment
scripts/setup-ssl.sh             # SSL certificate setup
scripts/local-dev.sh             # Local development helper
```

### CI/CD

```
.github/workflows/deploy.yml            # Standard CI/CD
.github/workflows/bluegreen-deploy.yml  # Blue/Green CI/CD
```

### Documentation

```
MASTER_DEPLOYMENT_GUIDE.md      # This file (complete guide)
ENVIRONMENTS_GUIDE.md           # Multi-environment details
COMPLETE_SETUP_GUIDE.md         # Setup instructions
REFLEX_DEPLOYMENT_GUIDE.md      # Reflex-specific guide
README.md                       # Quick reference
EC2_vs_FARGATE_GUIDE.md        # EC2 vs Fargate comparison
```

### Configuration

```
docker-compose.yml              # Local development
Dockerfile.reflex               # Container image
nginx-reverse-proxy.conf        # Nginx config (optional)
.env.example                    # Environment template
.env.staging.example            # Staging environment template
```

### Example Apps

```
example_app_structure/
├── main.py                     # Multi-app orchestrator
├── apps/
│   ├── dashboard/
│   ├── analytics/
│   └── settings/
└── shared/
    ├── components/
    └── state/
```

---

## Quick Reference Commands

### Local Development
```bash
docker-compose up -d                    # Start local
docker-compose logs -f                  # View logs
docker-compose down                     # Stop all
./scripts/local-dev.sh                  # Interactive menu
```

### Deployment
```bash
# Development
aws cloudformation create-stack --stack-name reflex-dev \
  --template-body file://ecs-reflex-development.yaml --capabilities CAPABILITY_IAM

# Staging
./scripts/deploy-staging.sh deploy

# Production
./scripts/deploy.sh

# Blue/Green
./scripts/bluegreen-deploy.sh deploy <image-uri>
```

### Monitoring
```bash
aws logs tail /ecs/reflex-production --follow
aws ecs describe-services --cluster <cluster> --services <service>
./scripts/bluegreen-deploy.sh status
```

### Scaling
```bash
aws ecs update-service --cluster <cluster> --service <service> --desired-count 4
```

### Rollback
```bash
./scripts/bluegreen-deploy.sh stop
```

### Cost Savings
```bash
# Delete dev when not in use
aws cloudformation delete-stack --stack-name reflex-dev

# Scale to zero
aws ecs update-service --desired-count 0
```

---

## Summary

You now have a complete, production-ready deployment system:

✅ **3 Environments**: Development ($31), Staging ($113), Production ($108)
✅ **Blue/Green Deployments**: Zero downtime with automatic rollback
✅ **HTTPS Everywhere**: SSL/TLS encryption with ACM
✅ **Custom Domains**: Route53 integration
✅ **Multi-App Support**: Run multiple Reflex apps in one deployment
✅ **Auto-Scaling**: CPU and memory-based scaling
✅ **CI/CD Pipeline**: Fully automated GitHub Actions
✅ **Monitoring**: CloudWatch logs, metrics, and alarms
✅ **Cost Optimization**: Multiple strategies to reduce costs
✅ **High Availability**: Multi-AZ deployment
✅ **Security**: Private subnets, encryption, IAM roles
✅ **Complete Documentation**: Everything you need to know

### Total Monthly Costs

- **Development**: ~$31/month
- **Staging**: ~$113/month
- **Production**: ~$108/month
- **All Three**: ~$252/month

With optimizations: ~$140-160/month for all environments

---

## Support & Resources

### Documentation
- This Guide: Complete reference
- AWS ECS Docs: https://docs.aws.amazon.com/ecs
- Reflex Docs: https://reflex.dev/docs
- GitHub Repo: Your repository

### Getting Help

1. Check troubleshooting section above
2. Review CloudWatch logs
3. Check GitHub Issues
4. AWS Support (if using support plan)

### Next Steps

1. ✅ **Start Local** - Test with docker-compose
2. ✅ **Deploy Dev** - Cost-optimized cloud environment
3. ✅ **Setup SSL** - Request ACM certificate
4. ✅ **Deploy Staging** - Production-like testing
5. ✅ **Deploy Production** - Blue/Green deployment
6. ✅ **Setup CI/CD** - Automate deployments
7. ✅ **Configure Monitoring** - Set up alarms
8. ✅ **Optimize Costs** - Review and reduce spending

---

**Your Reflex multi-app platform is production-ready!** 🚀

For questions or issues, refer to the specific guides or troubleshooting sections above.
