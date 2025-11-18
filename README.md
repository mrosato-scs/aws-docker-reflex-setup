# AWS Docker Setup for Reflex Applications

Complete AWS deployment system for Reflex applications with ECS, CloudFormation, Docker, and CI/CD automation.

## 🚀 Quick Start

**New to this project?** Start here:

```bash
# 1. Read the quick start guide
cat docs/setup/QUICK_START.md

# 2. Deploy to staging in 3 steps
cp config/examples/.env.staging.example .env.staging
# Edit .env.staging with your values
./scripts/deploy-staging.sh deploy

# Your app will be live at: https://staging.yourdomain.com
```

**Total time**: ~30 minutes (including AWS resource creation)

---

## 📁 Project Structure

```
AWS_Docker_Setup/
├── cloudformation/templates/   # AWS infrastructure templates
├── docs/                        # All documentation
│   ├── setup/                   # Quick start guides
│   └── guides/                  # Comprehensive guides
├── scripts/                     # Deployment automation
├── docker/examples/             # Docker configurations
├── config/examples/             # Environment templates
├── example_app_structure/       # Sample Reflex app
└── .github/workflows/           # CI/CD pipelines
```

**→ See [DIRECTORY_STRUCTURE.md](DIRECTORY_STRUCTURE.md) for complete details**

---

## 📚 Documentation

### Choose Your Path

| Your Goal | Read This Guide | Time |
|-----------|----------------|------|
| **Quick deployment** | [`docs/setup/QUICK_START.md`](docs/setup/QUICK_START.md) | 5 min |
| **Deploy existing Reflex app** | [`docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md`](docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md) | 90 min |
| **Production setup from scratch** | [`docs/guides/COMPLETE_SETUP_GUIDE.md`](docs/guides/COMPLETE_SETUP_GUIDE.md) | 2 hrs |
| **Understand everything** | [`docs/guides/MASTER_DEPLOYMENT_GUIDE.md`](docs/guides/MASTER_DEPLOYMENT_GUIDE.md) | Reference |
| **Plan multi-environment** | [`docs/guides/ENVIRONMENTS_GUIDE.md`](docs/guides/ENVIRONMENTS_GUIDE.md) | 30 min |
| **Choose EC2 vs Fargate** | [`docs/guides/EC2_vs_FARGATE_GUIDE.md`](docs/guides/EC2_vs_FARGATE_GUIDE.md) | 15 min |

---

## 🎯 What You Get

This system provides everything for production-ready AWS deployments:

### Infrastructure
- ✅ **AWS ECS** with Fargate (serverless containers)
- ✅ **Application Load Balancer** with HTTPS
- ✅ **RDS PostgreSQL** (managed database)
- ✅ **ElastiCache Redis** (managed cache)
- ✅ **Auto-scaling** (2-10 tasks based on CPU/memory)
- ✅ **Multi-AZ** high availability
- ✅ **CloudWatch** monitoring and logs
- ✅ **Route53** DNS integration

### Deployment Options
- ✅ **Development** environment (~$31/month)
- ✅ **Staging** environment (~$113/month)
- ✅ **Production** environment (~$108/month)
- ✅ **Blue/Green** deployments (zero downtime)
- ✅ **Multi-domain** support

### Automation
- ✅ **Interactive scripts** with back/restart navigation
- ✅ **GitHub Actions** CI/CD workflows
- ✅ **Docker Compose** for local development
- ✅ **Health checks** and monitoring
- ✅ **Auto-migrations** on deployment

---

## 🏗️ Available CloudFormation Templates

| Template | Purpose | Cost/Month |
|----------|---------|------------|
| **ecs-reflex-staging.yaml** | Staging with HTTPS, custom domain | ~$113 |
| **ecs-reflex-bluegreen.yaml** | Production with Blue/Green | ~$108 |
| **ecs-reflex-development.yaml** | Cost-optimized dev | ~$31 |
| **ecs-reflex-cloudformation.yaml** | Basic production | ~$60-80 |
| **ecs-reflex-multi-domain.yaml** | Multi-app with subdomains | ~$120 |
| **ecs-ec2-cloudformation.yaml** | EC2-based (vs Fargate) | Variable |

**Location**: `cloudformation/templates/`

---

## 🔧 Deployment Scripts

### Staging Deployment

```bash
# Interactive deployment (recommended)
./scripts/deploy-staging.sh deploy

# Other commands
./scripts/deploy-staging.sh test      # Test environment
./scripts/deploy-staging.sh outputs   # Show deployment info
./scripts/deploy-staging.sh cost      # Show cost estimate
./scripts/deploy-staging.sh delete    # Delete environment
```

### Production Deployment

```bash
# Standard deployment
./scripts/deploy.sh

# Blue/Green deployment (zero-downtime)
./scripts/bluegreen-deploy.sh deploy <image-uri>
./scripts/bluegreen-deploy.sh status
./scripts/bluegreen-deploy.sh test
./scripts/bluegreen-deploy.sh stop    # Rollback
```

### Local Development

```bash
# Start local development stack
docker-compose -f docker/examples/docker-compose.yml up

# Access at: http://localhost:8000
```

**→ See [DIRECTORY_STRUCTURE.md](DIRECTORY_STRUCTURE.md#scripts) for all script options**

---

## 💰 Cost Breakdown

| Environment | Services | Monthly Cost |
|-------------|----------|--------------|
| **Development** | 1 Fargate task, Container DB/Redis, HTTP only | ~$31 |
| **Staging** | 2 Fargate tasks, RDS, ElastiCache, HTTPS, NAT | ~$113 |
| **Production** | 2-10 Fargate tasks, RDS, ElastiCache, HTTPS | ~$108 |

**Cost Optimization**:
- Remove NAT Gateway: Save $32/month
- Use container DB: Save $30/month
- Single task in dev: Save $15/month
- RDS Reserved Instances: Save 40%

---

## 🚦 Getting Started

### Prerequisites

- ✅ AWS Account with admin access
- ✅ AWS CLI installed and configured
- ✅ Docker Desktop running
- ✅ (Optional) SSL certificate in ACM
- ✅ (Optional) Route53 hosted zone

### Installation

```bash
# Clone or navigate to this directory
cd C:\_rosato_code\PythonProject\AWS_Docker_Setup

# Make scripts executable (Git Bash/WSL/Mac)
chmod +x scripts/*.sh

# Or use PowerShell scripts on Windows
# (Already executable)
```

### First Deployment

**Option 1: Quick Start (5 minutes)**

```bash
# Follow the interactive quick start
cat docs/setup/QUICK_START.md
./scripts/deploy-staging.sh deploy
```

**Option 2: Deploy Your Existing Reflex App**

```bash
# Follow the step-by-step guide
cat docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md

# Copy deployment files to your project
cp -r scripts/ /path/to/your/reflex-app/
cp cloudformation/templates/ecs-reflex-staging.yaml /path/to/your/reflex-app/

# Deploy from your project
cd /path/to/your/reflex-app
./scripts/deploy-staging.sh deploy
```

---

## 🎮 Interactive Navigation

All deployment scripts include **interactive menus**:

```
AWS Region
Current value: us-east-1

  [1] Enter new value
  [2] Keep current value
  [b] Go back to previous question
  [r] Restart configuration from beginning
  [c] Cancel deployment

Choose option:
```

**Features**:
- ✅ Go back to fix mistakes
- ✅ Restart from beginning
- ✅ Cancel anytime
- ✅ Auto-detect AWS Account ID
- ✅ Validate all inputs

**No more Ctrl+C and starting over!**

---

## 📖 Example Application

**Location**: `example_app_structure/`

Sample multi-app Reflex application demonstrating:

- ✅ Multi-app routing architecture
- ✅ Shared state management (Redis-backed)
- ✅ Reusable UI components
- ✅ Health check endpoints
- ✅ API integration
- ✅ Best practices

```
example_app_structure/
├── apps/               # Individual app modules
│   ├── dashboard/
│   ├── analytics/
│   └── settings/
├── shared/             # Shared components and state
│   ├── components/
│   └── state/
└── main.py            # Central routing
```

---

## 🔄 CI/CD Automation

**Location**: `.github/workflows/`

### Available Workflows

**Standard Deployment** (`deploy.yml`):
- Triggers: Push to `main` or manual
- Steps: Build → Push ECR → Deploy CloudFormation → Test

**Blue/Green Deployment** (`bluegreen-deploy.yml`):
- Triggers: Push to `production` or manual
- Steps: Build → Deploy Green → Test → Switch Traffic → Terminate Blue

### Setup

```bash
# Add secrets to GitHub repository
# Settings → Secrets → Actions → New secret

# Required secrets:
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
AWS_REGION
ECR_REPOSITORY
CERTIFICATE_ARN
DB_PASSWORD
```

---

## 🛠️ Common Tasks

### View Logs

```bash
# Real-time logs
aws logs tail /ecs/<stack-name> --follow --region us-east-1

# Recent logs
aws logs tail /ecs/<stack-name> --since 30m
```

### Update Application

```bash
# Redeploy with new code
./scripts/deploy-staging.sh deploy

# Force new deployment (same code)
aws ecs update-service \
  --cluster <cluster-name> \
  --service <service-name> \
  --force-new-deployment
```

### Scale Service

```bash
# Manual scaling
aws ecs update-service \
  --cluster <cluster-name> \
  --service <service-name> \
  --desired-count 4
```

### Delete Environment

```bash
# Delete staging
./scripts/deploy-staging.sh delete

# Or via CloudFormation
aws cloudformation delete-stack --stack-name <stack-name>
```

---

## 🔍 Troubleshooting

### Common Issues

**Container keeps restarting**:
```bash
# Check logs
aws logs tail /ecs/<stack-name> --follow

# Common causes:
- Missing environment variables
- Database connection failed
- Health check failing
```

**Can't connect to RDS**:
```bash
# Check security group
# ECS task security group must be allowed in RDS security group inbound rules
```

**Health check failing**:
```bash
# Verify endpoint
curl https://yourdomain.com/health

# Should return: 200 OK
```

**→ See guides in `docs/guides/` for detailed troubleshooting**

---

## 📦 What's Included

### CloudFormation Templates (7)
- Production, Staging, Development environments
- Blue/Green deployment support
- Multi-domain configurations
- EC2 vs Fargate options

### Documentation (8 guides)
- Quick start
- Step-by-step deployment
- Complete setup
- Environment strategy
- Reflex-specific guide
- EC2 vs Fargate comparison
- Change log
- Master reference

### Scripts (6)
- Interactive staging deployment (Bash + PowerShell)
- Production deployment
- Blue/Green deployment
- SSL setup
- Local development
- Utility scripts

### Docker Files (4)
- Production Dockerfile (multi-stage)
- Docker Compose (full stack)
- Nginx configurations
- Examples for all services

### Example App (1)
- Multi-app Reflex structure
- Shared state management
- Reusable components
- Best practices

### CI/CD Workflows (2)
- Standard deployment
- Blue/Green deployment
- Automated testing
- Rollback support

---

## 🎯 Use Cases

### 1. Deploy a New Reflex App

```bash
# Copy example structure
cp -r example_app_structure/ my-app/
cd my-app/

# Customize your app
# ... develop your application ...

# Deploy to staging
cp ../AWS_Docker_Setup/scripts/ ./
./scripts/deploy-staging.sh deploy
```

### 2. Deploy Existing Reflex App

```bash
# Follow the guide
cat docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md

# Copy deployment files
cp -r scripts/ cloudformation/ /path/to/my/app/

# Deploy
cd /path/to/my/app
./scripts/deploy-staging.sh deploy
```

### 3. Local Development

```bash
# Use Docker Compose
docker-compose -f docker/examples/docker-compose.yml up

# Your app runs at: http://localhost:8000
# PostgreSQL at: localhost:5432
# Redis at: localhost:6379
```

### 4. Production with Zero Downtime

```bash
# Use Blue/Green deployment
./scripts/bluegreen-deploy.sh deploy <new-image-uri>

# Test green environment on port 8080
./scripts/bluegreen-deploy.sh test

# Traffic switches automatically after tests pass
# Old version terminates after 5 minutes
```

---

## 🔐 Security

All templates include:

- ✅ Non-root containers
- ✅ Private subnets for RDS/Redis
- ✅ Security groups with least privilege
- ✅ HTTPS with TLS 1.3
- ✅ Encrypted RDS storage
- ✅ Encrypted ElastiCache
- ✅ S3 encryption at rest
- ✅ Secrets in AWS Secrets Manager (recommended)
- ✅ VPC isolation
- ✅ CloudWatch logging

---

## 📊 Monitoring

### Built-in Monitoring

All deployments include:
- ✅ CloudWatch Logs (all container output)
- ✅ CloudWatch Metrics (CPU, memory, requests)
- ✅ Container Insights
- ✅ ALB access logs
- ✅ RDS performance insights
- ✅ Health checks every 30 seconds

### Recommended Alarms

```bash
# CPU high
aws cloudwatch put-metric-alarm \
  --alarm-name <stack>-cpu-high \
  --metric-name CPUUtilization \
  --threshold 80

# Memory high
# Unhealthy target count
# Database connections
```

---

## 🤝 Contributing

This is a comprehensive deployment system designed to be:
- **Modular**: Use only what you need
- **Extensible**: Add your own templates
- **Compatible**: Works with any Reflex app
- **Documented**: Every file has a purpose

---

## 📝 License

[Your License Here]

---

## 🙋 Support

**Questions?** Check:
1. [`DIRECTORY_STRUCTURE.md`](DIRECTORY_STRUCTURE.md) - File locations and purposes
2. [`docs/setup/QUICK_START.md`](docs/setup/QUICK_START.md) - Quick start
3. [`docs/guides/MASTER_DEPLOYMENT_GUIDE.md`](docs/guides/MASTER_DEPLOYMENT_GUIDE.md) - Complete reference
4. [`docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md`](docs/guides/DEPLOY_CLAIM_FORMS_GUIDE.md) - Step-by-step example

**Issues?** Check:
- CloudWatch Logs for errors
- Security group configurations
- Environment variable settings
- Health check endpoints

---

## 🚀 Next Steps

1. **Read**: [`docs/setup/QUICK_START.md`](docs/setup/QUICK_START.md)
2. **Deploy**: `./scripts/deploy-staging.sh deploy`
3. **Test**: `curl https://staging.yourdomain.com/health`
4. **Monitor**: Check CloudWatch Logs
5. **Scale**: Adjust auto-scaling in CloudFormation
6. **Optimize**: Review cost recommendations

**Happy deploying!** 🎉
