# AWS Docker Setup - Directory Structure

## 📁 Complete Directory Reference

This document provides a comprehensive overview of the project structure, what each file/folder does, and how to use them.

---

## Table of Contents

- [Root Directory](#root-directory)
- [CloudFormation Templates](#cloudformation-templates)
- [Documentation](#documentation)
- [Scripts](#scripts)
- [Docker](#docker)
- [Configuration](#configuration)
- [Example Applications](#example-applications)
- [CI/CD Workflows](#cicd-workflows)
- [File Index](#file-index)

---

## Root Directory

```
AWS_Docker_Setup/
├── cloudformation/           # CloudFormation infrastructure templates
├── config/                   # Configuration files and examples
├── docs/                     # All documentation
├── docker/                   # Docker files and examples
├── example_app_structure/    # Sample Reflex application structure
├── scripts/                  # Deployment and utility scripts
├── .github/                  # GitHub Actions CI/CD workflows
├── requirements.txt          # Python dependencies for Reflex apps
├── DIRECTORY_STRUCTURE.md    # This file
└── README.md                 # Main project README (moved to docs/)
```

---

## CloudFormation Templates

**Location**: `cloudformation/templates/`

These are AWS CloudFormation templates that define your infrastructure as code.

### Production Templates

| File | Purpose | Best For | Cost/Month |
|------|---------|----------|------------|
| `ecs-reflex-cloudformation.yaml` | **Basic production setup** | Single Reflex app with HTTPS | ~$60-80 |
| `ecs-reflex-multi-domain.yaml` | **Multi-domain routing** | Multiple apps on different subdomains | ~$80-100 |
| `ecs-reflex-bluegreen.yaml` | **Zero-downtime deployments** | Production with Blue/Green strategy | ~$108 |

### Environment-Specific Templates

| File | Purpose | Features | Cost/Month |
|------|---------|----------|------------|
| `ecs-reflex-staging.yaml` | **Staging environment** | HTTPS, Custom domain, NAT Gateway, RDS, Redis | ~$113 |
| `ecs-reflex-development.yaml` | **Development environment** | Cost-optimized, container DB/Redis | ~$31 |

### Alternative Templates

| File | Purpose | When to Use |
|------|---------|-------------|
| `ecs-cloudformation.yaml` | Basic ECS Fargate | Learning/testing CloudFormation |
| `ecs-ec2-cloudformation.yaml` | EC2-based deployment | Need direct server access or 24/7 workloads |

### Template Components

Each CloudFormation template creates:

- ✅ **VPC** with public/private subnets across 2 availability zones
- ✅ **ECS Cluster** (Fargate or EC2)
- ✅ **Application Load Balancer** with HTTPS support
- ✅ **RDS PostgreSQL** database (managed)
- ✅ **ElastiCache Redis** for caching (managed)
- ✅ **Auto-scaling** policies (CPU and memory based)
- ✅ **CloudWatch Logs** for monitoring
- ✅ **Route53 DNS** records (optional)
- ✅ **NAT Gateway** for private subnet internet access
- ✅ **Security Groups** with least-privilege access

### How to Use

```bash
# Deploy a template
aws cloudformation create-stack \
  --stack-name my-reflex-app \
  --template-body file://cloudformation/templates/ecs-reflex-staging.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=<ECR-image-uri> \
    ParameterKey=CertificateArn,ParameterValue=<ACM-cert-arn> \
  --capabilities CAPABILITY_IAM
```

Or use the deployment scripts (easier):
```bash
./scripts/deploy-staging.sh deploy
```

---

## Documentation

**Location**: `docs/`

### Setup Documentation

**Location**: `docs/setup/`

| File | Description | When to Read |
|------|-------------|--------------|
| `QUICK_START.md` | 5-minute quick start guide | **Start here!** First-time setup |

### Comprehensive Guides

**Location**: `docs/guides/`

| File | Description | Use Case |
|------|-------------|----------|
| **MASTER_DEPLOYMENT_GUIDE.md** | Complete reference for all environments | Comprehensive documentation |
| **DEPLOY_CLAIM_FORMS_GUIDE.md** | Step-by-step for deploying reflex-claim-forms | Deploying existing Reflex app |
| **COMPLETE_SETUP_GUIDE.md** | Production-ready setup with HTTPS and CI/CD | Setting up production from scratch |
| **REFLEX_DEPLOYMENT_GUIDE.md** | Reflex-specific deployment details | Understanding Reflex deployment |
| **ENVIRONMENTS_GUIDE.md** | Multi-environment strategy (Dev/Staging/Prod) | Planning environment architecture |
| **EC2_vs_FARGATE_GUIDE.md** | Comparison of deployment options | Choosing between EC2 and Fargate |
| **CHANGES.md** | Recent updates and changes | Understanding what's new |

### Guide Selection

**New to the project?**
→ Start with `docs/setup/QUICK_START.md`

**Deploying an existing Reflex app?**
→ Use `docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md`

**Setting up production?**
→ Follow `docs/guides/COMPLETE_SETUP_GUIDE.md`

**Need comprehensive reference?**
→ Read `docs/guides/MASTER_DEPLOYMENT_GUIDE.md`

**Planning multiple environments?**
→ Check `docs/guides/ENVIRONMENTS_GUIDE.md`

**Choosing EC2 vs Fargate?**
→ Review `docs/guides/EC2_vs_FARGATE_GUIDE.md`

---

## Scripts

**Location**: `scripts/`

Automated deployment and utility scripts for easy deployments.

### Deployment Scripts

| Script | Platform | Purpose | Usage |
|--------|----------|---------|-------|
| `deploy-staging.sh` | Bash | Deploy to staging environment | `./scripts/deploy-staging.sh deploy` |
| `deploy-staging.ps1` | PowerShell | Deploy to staging (Windows) | `.\scripts\deploy-staging.ps1` |
| `deploy.sh` | Bash | Deploy to production | `./scripts/deploy.sh` |
| `bluegreen-deploy.sh` | Bash | Blue/Green production deployment | `./scripts/bluegreen-deploy.sh deploy <image>` |

### Utility Scripts

| Script | Purpose | Usage |
|--------|---------|-------|
| `setup-ssl.sh` | Request and configure SSL certificates | `./scripts/setup-ssl.sh yourdomain.com` |
| `local-dev.sh` | Start local development environment | `./scripts/local-dev.sh` |

### Script Features

All deployment scripts include:

- ✅ **Interactive prompts** with navigation (go back, restart, cancel)
- ✅ **Auto-detection** of AWS Account ID
- ✅ **Validation** of prerequisites (AWS CLI, Docker, credentials)
- ✅ **SSL certificate verification**
- ✅ **Route53 hosted zone validation**
- ✅ **Configuration saving** (.env files for reuse)
- ✅ **Health checks** after deployment
- ✅ **Cost estimates**
- ✅ **Comprehensive error handling**

### Navigation Options

When running deployment scripts:
- **[1]** Enter new value
- **[2]** Keep current value
- **[b]** Go back to previous question
- **[r]** Restart configuration from beginning
- **[c]** Cancel deployment

### Common Commands

```bash
# Deploy staging environment
./scripts/deploy-staging.sh deploy

# Test staging environment
./scripts/deploy-staging.sh test

# Show cost estimate
./scripts/deploy-staging.sh cost

# View deployment outputs
./scripts/deploy-staging.sh outputs

# Delete staging environment
./scripts/deploy-staging.sh delete

# Deploy with Blue/Green
./scripts/bluegreen-deploy.sh deploy <image-uri>

# Check Blue/Green status
./scripts/bluegreen-deploy.sh status

# Test Green environment
./scripts/bluegreen-deploy.sh test

# Stop deployment (rollback)
./scripts/bluegreen-deploy.sh stop
```

---

## Docker

**Location**: `docker/examples/`

Docker configuration files for local development and deployment.

### Files

| File | Purpose | Usage |
|------|---------|-------|
| `Dockerfile.reflex` | Multi-stage production Dockerfile for Reflex | Used by deployment scripts |
| `docker-compose.yml` | Full local dev stack (app + PostgreSQL + Redis) | `docker-compose up` |
| `nginx.conf` | Nginx configuration for Reflex | Optional reverse proxy |
| `nginx-reverse-proxy.conf` | Advanced Nginx reverse proxy config | Multi-app routing |

### Dockerfile.reflex

**Multi-stage build** optimized for Reflex applications:

**Stage 1 - Builder (Frontend Compilation)**:
- Base: Python 3.11-slim
- Installs Node.js 18 (required for Reflex frontend)
- Copies requirements.txt and installs dependencies
- Runs `reflex init` and `reflex export --frontend-only`
- Compiles frontend assets to `.web/` directory

**Stage 2 - Runtime (Production)**:
- Base: Python 3.11-slim
- Installs Node.js 18
- Creates non-root user `reflex` (uid: 1000)
- Copies dependencies and compiled frontend
- Exposes port 8000
- Runs: `reflex run --env prod --backend-only`

**Features**:
- Minimal image size (multi-stage)
- Security (non-root user)
- Health checks
- Production-optimized

### docker-compose.yml

**Services**:
- **reflex-app**: Your Reflex application (port 8000)
- **postgres**: PostgreSQL 15 database (port 5432)
- **redis**: Redis 7 cache (port 6379)
- **nginx** (optional): Reverse proxy (ports 80/443)

**Features**:
- Volume persistence for database and uploads
- Health checks for all services
- Environment variable configuration
- Automatic networking

**Usage**:
```bash
# Start all services
docker-compose -f docker/examples/docker-compose.yml up

# Start in background
docker-compose -f docker/examples/docker-compose.yml up -d

# View logs
docker-compose -f docker/examples/docker-compose.yml logs -f

# Stop all services
docker-compose -f docker/examples/docker-compose.yml down

# Stop and remove volumes
docker-compose -f docker/examples/docker-compose.yml down -v
```

### Nginx Configurations

**nginx.conf**: Basic reverse proxy for single Reflex app

**nginx-reverse-proxy.conf**: Advanced configuration with:
- Multi-app routing
- WebSocket support
- Static file caching
- SSL/TLS termination
- Load balancing
- Security headers

---

## Configuration

**Location**: `config/examples/`

Example configuration files for different environments.

### Files

| File | Purpose | Usage |
|------|---------|-------|
| `.env.example` | Production environment template | Copy to `.env` and customize |
| `.env.staging.example` | Staging environment template | Copy to `.env.staging` and customize |

### Configuration Variables

#### Required Variables

```bash
# AWS Configuration
AWS_REGION=us-east-1
AWS_ACCOUNT_ID=123456789012

# ECR Repository
ECR_REPOSITORY=reflex-app

# Stack Name
STACK_NAME=reflex-production

# SSL Certificate (for HTTPS)
CERTIFICATE_ARN=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx

# Custom Domain
BASE_DOMAIN=yourdomain.com
HOSTED_ZONE_ID=Z1234567890ABC

# Database
DB_PASSWORD=SecurePassword123!

# ECS Configuration
DESIRED_COUNT=2
```

#### Optional Variables

```bash
# Staging subdomain (for staging environment)
STAGING_SUBDOMAIN=staging

# Auto-scaling
MIN_CAPACITY=2
MAX_CAPACITY=10

# Feature flags
ENABLE_AUTO_SCALING=true
ENABLE_HTTPS_REDIRECT=true
```

### How to Use

```bash
# For staging deployment
cp config/examples/.env.staging.example .env.staging
# Edit .env.staging with your values
./scripts/deploy-staging.sh deploy

# For production deployment
cp config/examples/.env.example .env
# Edit .env with your values
./scripts/deploy.sh
```

**Note**: The deployment scripts will prompt you for all values interactively, so `.env` files are optional but convenient for repeated deployments.

---

## Example Applications

**Location**: `example_app_structure/`

Sample Reflex application demonstrating best practices for multi-app architecture.

### Structure

```
example_app_structure/
├── apps/                      # Individual application modules
│   ├── dashboard/
│   │   ├── __init__.py
│   │   └── dashboard.py       # Dashboard app component
│   ├── analytics/
│   │   ├── __init__.py
│   │   └── analytics.py       # Analytics app component
│   └── settings/
│       ├── __init__.py
│       └── settings.py        # Settings app component
├── shared/                    # Shared code across apps
│   ├── __init__.py
│   ├── components/            # Reusable UI components
│   │   ├── navbar.py
│   │   ├── sidebar.py
│   │   └── layout.py
│   └── state/                 # Shared Reflex state
│       ├── auth_state.py      # Authentication state (Redis-backed)
│       └── config.py          # Configuration state
└── main.py                    # Main entry point - routes all apps
```

### Key Concepts Demonstrated

1. **Multi-App Routing**
   - Central `main.py` imports and routes multiple apps
   - Each app is independent but shares state

2. **Shared State Management**
   - Redis-backed authentication state
   - Session persistence across containers
   - Centralized configuration

3. **Reusable Components**
   - Navbar, sidebar, layout components
   - Consistent UI across all apps

4. **Health Check Endpoint**
   - `/health` endpoint for load balancer
   - Returns app status and version

5. **API Integration**
   - FastAPI endpoints alongside Reflex
   - RESTful API for external integration

### How to Use

```bash
# Copy example structure to your project
cp -r example_app_structure/ my-reflex-project/

# Customize apps, components, and state
# Then deploy using deployment scripts
```

---

## CI/CD Workflows

**Location**: `.github/workflows/`

GitHub Actions workflows for automated deployments.

### Workflows

| File | Purpose | Trigger |
|------|---------|---------|
| `deploy.yml` | Standard deployment | Push to `main` branch or manual |
| `bluegreen-deploy.yml` | Blue/Green deployment | Push to `production` branch or manual |

### deploy.yml

**Triggers**:
- Push to `main` branch
- Manual workflow dispatch

**Steps**:
1. Checkout code
2. Configure AWS credentials
3. Login to ECR
4. Build Docker image
5. Push to ECR
6. Deploy CloudFormation stack
7. Update ECS service
8. Run smoke tests
9. Notify on failure

**Required Secrets**:
- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_REGION`
- `ECR_REPOSITORY`
- `CERTIFICATE_ARN`
- `DB_PASSWORD`

### bluegreen-deploy.yml

**Triggers**:
- Push to `production` branch
- Manual workflow dispatch

**Steps**:
1. Build and push Docker image
2. Create Blue/Green deployment via CodeDeploy
3. Test Green environment (port 8080)
4. Wait for manual approval (optional)
5. Switch traffic to Green
6. Terminate Blue tasks (configurable delay)
7. Monitor for errors
8. Auto-rollback on failure

**Required Secrets**:
Same as `deploy.yml` plus:
- `CODEDEPLOY_APPLICATION_NAME`
- `CODEDEPLOY_DEPLOYMENT_GROUP`

### Setup GitHub Actions

```bash
# 1. Add secrets to GitHub repository
# Settings → Secrets and variables → Actions → New repository secret

# 2. Update workflow files with your values
# .github/workflows/deploy.yml
# .github/workflows/bluegreen-deploy.yml

# 3. Push to trigger deployment
git add .
git commit -m "Configure CI/CD"
git push origin main  # Triggers deploy.yml
```

---

## File Index

### Quick Reference

#### Root Level
- `requirements.txt` - Python dependencies for Reflex applications
- `DIRECTORY_STRUCTURE.md` - This file

#### CloudFormation Templates (`cloudformation/templates/`)
- Production: `ecs-reflex-cloudformation.yaml`, `ecs-reflex-multi-domain.yaml`, `ecs-reflex-bluegreen.yaml`
- Environments: `ecs-reflex-staging.yaml`, `ecs-reflex-development.yaml`
- Alternatives: `ecs-cloudformation.yaml`, `ecs-ec2-cloudformation.yaml`

#### Documentation (`docs/`)
- **Setup**: `setup/QUICK_START.md`
- **Guides**: `guides/MASTER_DEPLOYMENT_GUIDE.md`, `guides/DEPLOY_CLAIM_FORMS_GUIDE.md`, etc.
- **Main**: `README.md`

#### Scripts (`scripts/`)
- **Deployment**: `deploy-staging.sh`, `deploy-staging.ps1`, `deploy.sh`, `bluegreen-deploy.sh`
- **Utilities**: `setup-ssl.sh`, `local-dev.sh`

#### Docker (`docker/examples/`)
- `Dockerfile.reflex`, `docker-compose.yml`, `nginx.conf`, `nginx-reverse-proxy.conf`

#### Configuration (`config/examples/`)
- `.env.example`, `.env.staging.example`

#### Examples (`example_app_structure/`)
- Sample multi-app Reflex application

#### CI/CD (`.github/workflows/`)
- `deploy.yml`, `bluegreen-deploy.yml`

---

## Usage Patterns

### Pattern 1: First-Time Setup

```bash
1. Read: docs/setup/QUICK_START.md
2. Copy: config/examples/.env.staging.example → .env.staging
3. Run: ./scripts/deploy-staging.sh deploy
4. Verify: curl https://staging.yourdomain.com/health
```

### Pattern 2: Deploy Existing Reflex App

```bash
1. Read: docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md
2. Copy deployment files to your project
3. Modify CloudFormation template for your app
4. Run: ./scripts/deploy-staging.sh deploy
```

### Pattern 3: Local Development

```bash
1. Copy: docker/examples/docker-compose.yml → ./
2. Edit environment variables
3. Run: docker-compose up
4. Access: http://localhost:8000
```

### Pattern 4: Production Deployment

```bash
1. Read: docs/guides/COMPLETE_SETUP_GUIDE.md
2. Set up SSL certificate: ./scripts/setup-ssl.sh yourdomain.com
3. Configure: .env file with production values
4. Deploy: ./scripts/deploy.sh
5. Or use Blue/Green: ./scripts/bluegreen-deploy.sh deploy
```

### Pattern 5: Multi-Environment Strategy

```bash
1. Read: docs/guides/ENVIRONMENTS_GUIDE.md
2. Deploy dev: Use ecs-reflex-development.yaml
3. Deploy staging: Use ecs-reflex-staging.yaml
4. Deploy production: Use ecs-reflex-bluegreen.yaml
5. Set up CI/CD: Configure .github/workflows/
```

---

## Cost Summary

| Environment | Template | Monthly Cost |
|-------------|----------|--------------|
| **Development** | `ecs-reflex-development.yaml` | ~$31 |
| **Staging** | `ecs-reflex-staging.yaml` | ~$113 |
| **Production** | `ecs-reflex-bluegreen.yaml` | ~$108 |
| **Production (multi-domain)** | `ecs-reflex-multi-domain.yaml` | ~$120 |

**Cost Optimization Tips**:
- Use Development environment for testing (~$31/month)
- Remove NAT Gateway if not needed (saves $32/month)
- Use container-based DB/Redis in dev (saves $30/month)
- Scale down to 1 task in dev (saves $15/month)
- Use Reserved Instances for RDS (saves 40%)

---

## Support and Troubleshooting

### Common Issues

**Issue**: Scripts can't find CloudFormation templates
**Fix**: Update script paths or copy templates to project root

**Issue**: Docker build fails
**Fix**: Ensure `requirements.txt` exists in project root

**Issue**: Health check fails
**Fix**: Verify app runs on port 8000 and has `/health` endpoint

**Issue**: Can't connect to RDS
**Fix**: Check security group allows ECS tasks on port 5432

### Getting Help

1. **Check documentation**: Start with relevant guide in `docs/guides/`
2. **Review logs**: `aws logs tail /ecs/<stack-name> --follow`
3. **Validate configuration**: Ensure all required env vars are set
4. **Test locally**: Use `docker-compose` to test before AWS deployment

---

## Maintenance

### Keeping Up to Date

```bash
# Update deployment scripts
git pull origin main

# Update CloudFormation templates
# Review changes in cloudformation/templates/

# Update documentation
# Check docs/guides/CHANGES.md for recent updates
```

### Best Practices

1. **Version control**: Commit .env.example files, not actual .env files
2. **Secrets**: Use AWS Secrets Manager for sensitive data in production
3. **Backups**: Regular RDS snapshots (configured in templates)
4. **Monitoring**: Set up CloudWatch alarms for critical metrics
5. **Testing**: Test in development → staging → production
6. **Documentation**: Keep CHANGES.md updated with modifications

---

## Quick Commands Reference

```bash
# Deploy to staging
./scripts/deploy-staging.sh deploy

# Deploy to production
./scripts/deploy.sh

# Blue/Green deployment
./scripts/bluegreen-deploy.sh deploy <image-uri>

# Local development
docker-compose -f docker/examples/docker-compose.yml up

# View logs
aws logs tail /ecs/<stack-name> --follow

# Update service (force new deployment)
aws ecs update-service \
  --cluster <cluster-name> \
  --service <service-name> \
  --force-new-deployment

# Delete stack
./scripts/deploy-staging.sh delete

# Request SSL certificate
./scripts/setup-ssl.sh yourdomain.com
```

---

## Summary

This project provides a **complete AWS deployment system** for Reflex applications with:

✅ **7 CloudFormation templates** for different use cases
✅ **Interactive deployment scripts** with navigation
✅ **Comprehensive documentation** for all scenarios
✅ **Example application structure** demonstrating best practices
✅ **Docker configurations** for local development
✅ **CI/CD workflows** for automated deployments
✅ **Multi-environment support** (Dev/Staging/Production)
✅ **Blue/Green deployments** for zero-downtime updates
✅ **Auto-scaling** and high availability
✅ **HTTPS** and custom domain support
✅ **Managed services** (RDS, ElastiCache, ALB)

**Total setup time**: 30-90 minutes depending on complexity
**Monthly cost**: $31-$120 depending on environment

For questions or issues, refer to the relevant guide in `docs/guides/`.
