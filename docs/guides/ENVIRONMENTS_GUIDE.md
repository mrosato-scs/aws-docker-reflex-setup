# Multi-Environment & Blue/Green Deployment Guide

Complete guide for managing Development, Staging, and Production environments with Blue/Green deployments.

---

## Table of Contents

1. [Overview](#overview)
2. [Environment Comparison](#environment-comparison)
3. [Development Environment](#development-environment)
4. [Production Environment (Blue/Green)](#production-environment-bluegreen)
5. [Blue/Green Deployment Process](#bluegreen-deployment-process)
6. [CI/CD Pipeline](#cicd-pipeline)
7. [Cost Optimization](#cost-optimization)
8. [Best Practices](#best-practices)

---

## Overview

### Environment Strategy

```
┌─────────────────────────────────────────────────────────────┐
│                      Development                            │
│  - Single task                                              │
│  - Container-based DB/Redis                                 │
│  - HTTP only                                                │
│  - Cost: ~$31/month                                         │
│  - Purpose: Feature development, testing                    │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼ Push to develop branch
┌─────────────────────────────────────────────────────────────┐
│                       Staging                               │
│  - 2 tasks                                                  │
│  - Managed RDS/ElastiCache                                  │
│  - HTTPS optional                                           │
│  - Cost: ~$78/month                                         │
│  - Purpose: Integration testing, QA                         │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼ Merge to main branch
┌─────────────────────────────────────────────────────────────┐
│                   Production (Blue/Green)                   │
│  - 2+ tasks with auto-scaling                               │
│  - Managed RDS/ElastiCache                                  │
│  - HTTPS enforced                                           │
│  - Blue/Green deployments                                   │
│  - Cost: ~$108/month                                        │
│  - Purpose: Live production traffic                         │
└─────────────────────────────────────────────────────────────┘
```

---

## Environment Comparison

| Feature | Development | Staging | Production |
|---------|-------------|---------|------------|
| **Compute** | 1 task (256 CPU, 512 MB) | 2 tasks (512 CPU, 1 GB) | 2+ tasks (512 CPU, 1 GB) |
| **Database** | Container PostgreSQL | RDS db.t3.micro | RDS db.t3.small |
| **Cache** | Container Redis | ElastiCache t3.micro | ElastiCache t3.small |
| **HTTPS** | No | Optional | Required |
| **Custom Domain** | No | Optional | Yes |
| **NAT Gateway** | No | Optional | Yes |
| **Auto-Scaling** | No | No | Yes |
| **Deployment** | Rolling update | Rolling update | Blue/Green |
| **Backups** | None | Daily (7 days) | Daily (7 days) |
| **Monitoring** | Basic | Standard | Enhanced |
| **Cost/Month** | ~$31 | ~$78 | ~$108 |

---

## Development Environment

### Purpose
- Feature development
- Bug fixing
- Local-like cloud environment
- Cost-optimized for individual developers

### Key Features
- **Cost-Optimized**: Uses container-based databases instead of managed services
- **No NAT Gateway**: Everything runs in public subnets to save $32/month
- **HTTP Only**: No SSL certificate required
- **Single Task**: Minimal compute resources
- **No Backups**: Can be torn down and recreated easily

### Deploy Development Environment

```bash
# Using CloudFormation
aws cloudformation create-stack \
  --stack-name reflex-dev \
  --template-body file://ecs-reflex-development.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:dev \
    ParameterKey=DeveloperName,ParameterValue=john \
    ParameterKey=UseRDS,ParameterValue=false \
    ParameterKey=UseElastiCache,ParameterValue=false \
    ParameterKey=UseNATGateway,ParameterValue=false \
    ParameterKey=DesiredCount,ParameterValue=1 \
  --capabilities CAPABILITY_IAM
```

### Cost Breakdown (Minimal)

```
Fargate (1 task, 256 CPU, 512 MB):  ~$15/month
PostgreSQL (container):              $0
Redis (container):                   $0
ALB:                                 ~$16/month
NAT Gateway:                         $0
─────────────────────────────────────────────
TOTAL:                               ~$31/month
```

### Cost Breakdown (With Managed Services)

```
Fargate (1 task):                    ~$15/month
RDS db.t3.micro:                     ~$15/month
ElastiCache t3.micro:                ~$15/month
ALB:                                 ~$16/month
NAT Gateway:                         ~$32/month
─────────────────────────────────────────────
TOTAL:                               ~$93/month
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
# Delete stack when not in use
aws cloudformation delete-stack \
  --stack-name reflex-dev

# Recreate when needed
```

---

## Production Environment (Blue/Green)

### Purpose
- Live production traffic
- Zero-downtime deployments
- Automatic rollback on failure
- High availability

### Key Features
- **Blue/Green Deployments**: Zero downtime
- **Auto-Scaling**: CPU and memory based
- **HTTPS Required**: SSL/TLS enforcement
- **High Availability**: Multi-AZ deployment
- **Automatic Rollback**: On deployment failure
- **CloudWatch Alarms**: Monitoring and alerts
- **Managed Services**: RDS and ElastiCache for reliability

### Deploy Production (Blue/Green)

```bash
# Deploy CloudFormation stack
aws cloudformation create-stack \
  --stack-name reflex-production \
  --template-body file://ecs-reflex-bluegreen.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:latest \
    ParameterKey=DBPassword,ParameterValue=YourSecurePassword123! \
    ParameterKey=CertificateArn,ParameterValue=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx \
    ParameterKey=BaseDomain,ParameterValue=yourdomain.com \
    ParameterKey=HostedZoneId,ParameterValue=Z1234567890ABC \
    ParameterKey=DesiredCount,ParameterValue=2 \
    ParameterKey=TrafficShiftMinutes,ParameterValue=5 \
    ParameterKey=TerminationWaitMinutes,ParameterValue=5 \
    ParameterKey=AutoRollbackEnabled,ParameterValue=true \
  --capabilities CAPABILITY_IAM
```

### Cost Breakdown

```
Fargate (2 tasks, 512 CPU, 1 GB):    ~$30/month
RDS db.t3.micro:                     ~$15/month
ElastiCache t3.micro:                ~$15/month
ALB:                                 ~$16/month
NAT Gateway:                         ~$32/month
─────────────────────────────────────────────
TOTAL:                               ~$108/month
```

---

## Blue/Green Deployment Process

### What is Blue/Green Deployment?

Blue/Green deployment is a technique that reduces downtime and risk by running two identical production environments (Blue and Green).

```
┌──────────────────────────────────────────────────────────┐
│                    Initial State                         │
│                                                          │
│  Production Traffic → Blue Environment (v1.0)           │
│                                                          │
│  Green Environment: Empty                                │
└──────────────────────────────────────────────────────────┘
                          │
                          ▼
┌──────────────────────────────────────────────────────────┐
│                 Step 1: Deploy to Green                  │
│                                                          │
│  Production Traffic → Blue Environment (v1.0)           │
│                                                          │
│  Green Environment ← New version (v2.0) deployed        │
└──────────────────────────────────────────────────────────┘
                          │
                          ▼
┌──────────────────────────────────────────────────────────┐
│                 Step 2: Health Checks                    │
│                                                          │
│  Production Traffic → Blue Environment (v1.0)           │
│                                                          │
│  Green Environment ← Health checks running              │
│                      (port 8080 for testing)             │
└──────────────────────────────────────────────────────────┘
                          │
                          ▼
┌──────────────────────────────────────────────────────────┐
│            Step 3: Gradual Traffic Shift                 │
│                                                          │
│  80% Traffic → Blue Environment (v1.0)                  │
│  20% Traffic → Green Environment (v2.0)                 │
│                                                          │
│  (Traffic shifts gradually over 5 minutes)               │
└──────────────────────────────────────────────────────────┘
                          │
                          ▼
┌──────────────────────────────────────────────────────────┐
│              Step 4: Complete Cutover                    │
│                                                          │
│  Production Traffic → Green Environment (v2.0)          │
│                                                          │
│  Blue Environment: Standby (will be terminated)         │
└──────────────────────────────────────────────────────────┘
                          │
                          ▼
┌──────────────────────────────────────────────────────────┐
│            Step 5: Terminate Blue (after 5 min)          │
│                                                          │
│  Production Traffic → Green Environment (v2.0)          │
│                                                          │
│  Blue Environment: Terminated                            │
│                                                          │
│  (Green becomes the new Blue for next deployment)        │
└──────────────────────────────────────────────────────────┘
```

### Benefits

✅ **Zero Downtime** - Traffic shifts gradually
✅ **Instant Rollback** - Just redirect traffic back to Blue
✅ **Safe Testing** - Test Green on port 8080 before traffic shift
✅ **Automatic Rollback** - On health check failures
✅ **Canary Testing** - Gradual traffic shift detects issues early

### Deployment Parameters

```yaml
TrafficShiftMinutes: 5        # How long to shift traffic (1-60 minutes)
TrafficShiftPercentage: 20    # % to shift per interval (10-50%)
TerminationWaitMinutes: 5     # How long to wait before terminating Blue
AutoRollbackEnabled: true     # Auto-rollback on failure
```

### Traffic Shift Strategies

**Linear (Default):**
- Shifts 20% every minute for 5 minutes
- 0min: 0% → 1min: 20% → 2min: 40% → 3min: 60% → 4min: 80% → 5min: 100%

**Custom Options:**
```bash
# Canary (slower, safer)
TrafficShiftMinutes: 10
TrafficShiftPercentage: 10

# Fast (riskier)
TrafficShiftMinutes: 2
TrafficShiftPercentage: 50
```

---

## Blue/Green Deployment Walkthrough

### Method 1: Using Automated Script

```bash
# Make executable
chmod +x scripts/bluegreen-deploy.sh

# Start deployment
./scripts/bluegreen-deploy.sh deploy \
  123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:v2.0

# The script will:
# 1. Get current task definition
# 2. Create new task definition with new image
# 3. Create AppSpec for CodeDeploy
# 4. Test green environment
# 5. Start Blue/Green deployment
# 6. Monitor progress
# 7. Clean up
```

### Method 2: Using GitHub Actions (Recommended)

```bash
# Just push to main branch
git add .
git commit -m "Deploy new version"
git push origin main

# GitHub Actions will:
# 1. Run tests
# 2. Build Docker image
# 3. Push to ECR
# 4. Create Blue/Green deployment
# 5. Monitor deployment
# 6. Run smoke tests
# 7. Send notifications
```

### Method 3: Manual Deployment

```bash
# 1. Get current task definition
TASK_DEF_ARN=$(aws ecs describe-services \
  --cluster reflex-production-Cluster \
  --services reflex-production-reflex-service \
  --query 'services[0].taskDefinition' \
  --output text)

# 2. Download task definition
aws ecs describe-task-definition \
  --task-definition $TASK_DEF_ARN \
  --query taskDefinition > task-def.json

# 3. Clean and update task definition
jq 'del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities, .registeredAt, .registeredBy)' \
  task-def.json > task-def-clean.json

jq --arg IMAGE "123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:v2.0" \
  '.containerDefinitions[0].image = $IMAGE' \
  task-def-clean.json > new-task-def.json

# 4. Register new task definition
NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
  --cli-input-json file://new-task-def.json \
  --query 'taskDefinition.taskDefinitionArn' \
  --output text)

# 5. Create AppSpec
cat > appspec.json <<EOF
{
  "version": 1,
  "Resources": [{
    "TargetService": {
      "Type": "AWS::ECS::Service",
      "Properties": {
        "TaskDefinition": "${NEW_TASK_DEF_ARN}",
        "LoadBalancerInfo": {
          "ContainerName": "reflex-app",
          "ContainerPort": 8000
        },
        "PlatformVersion": "LATEST"
      }
    }
  }]
}
EOF

# 6. Create deployment
aws deploy create-deployment \
  --application-name reflex-production-CodeDeploy \
  --deployment-group-name reflex-production-DeploymentGroup \
  --revision "{\"revisionType\":\"AppSpecContent\",\"appSpecContent\":{\"content\":\"$(cat appspec.json | jq -c .)\"}}" \
  --description "Manual Blue/Green deployment"
```

### Test Green Before Traffic Shift

```bash
# Get ALB DNS
ALB_DNS=$(aws elbv2 describe-load-balancers \
  --names reflex-production-ALB \
  --query 'LoadBalancers[0].DNSName' \
  --output text)

# Test green environment (port 8080)
curl http://${ALB_DNS}:8080/health
curl http://${ALB_DNS}:8080/

# If tests pass, traffic will automatically shift
```

### Monitor Deployment

```bash
# Get deployment ID from output or:
DEPLOYMENT_ID=$(aws deploy list-deployments \
  --application-name reflex-production-CodeDeploy \
  --deployment-group-name reflex-production-DeploymentGroup \
  --max-items 1 \
  --query 'deployments[0]' \
  --output text)

# Watch deployment status
watch -n 5 aws deploy get-deployment \
  --deployment-id $DEPLOYMENT_ID \
  --query 'deploymentInfo.status'

# Or use script
./scripts/bluegreen-deploy.sh status $DEPLOYMENT_ID
```

### Stop Deployment (Trigger Rollback)

```bash
# Stop and rollback
./scripts/bluegreen-deploy.sh stop

# Or manually
aws deploy stop-deployment \
  --deployment-id $DEPLOYMENT_ID \
  --auto-rollback-enabled
```

---

## CI/CD Pipeline

### GitHub Actions Workflow

The blue/green deployment is fully automated via GitHub Actions:

```yaml
# Trigger on push to main
git push origin main

# Workflow steps:
1. Run tests
2. Build Docker image
3. Push to ECR
4. Create new task definition
5. Start Blue/Green deployment
6. Monitor deployment progress
7. Run smoke tests on production
8. Send Slack notification
```

### Required GitHub Secrets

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

### Manual Trigger

```bash
# Trigger from GitHub UI
# Go to Actions → Blue/Green Deployment → Run workflow
# Select environment: production
```

---

## Cost Optimization

### Development Cost Savings

**Maximum Savings (~$31/month):**
```bash
UseRDS=false              # Save $15 (use container)
UseElastiCache=false      # Save $15 (use container)
UseNATGateway=false       # Save $32 (use public subnets)
DesiredCount=1            # Save $15 (single task)
```

**Moderate Savings (~$46/month):**
```bash
UseRDS=false              # Save $15
UseElastiCache=false      # Save $15
UseNATGateway=false       # Save $32
DesiredCount=1            # Save $15
```

### Production Cost Optimization

**Reserved Instances (RDS):**
```bash
# 1-year reservation: 40% savings
# 3-year reservation: 60% savings

# Save ~$100/year on RDS
```

**Reserved Cache Nodes:**
```bash
# 1-year reservation: 35% savings
# Save ~$60/year on ElastiCache
```

**Savings Plans (Fargate):**
```bash
# 1-year commitment: 20% savings
# Save ~$70/year on Fargate
```

### Stop Dev When Not in Use

```bash
# Scale to zero
aws ecs update-service \
  --cluster reflex-dev-Cluster \
  --service reflex-dev-reflex-service \
  --desired-count 0

# Or delete entirely
aws cloudformation delete-stack --stack-name reflex-dev
```

---

## Best Practices

### Environment Management

1. **Use Separate AWS Accounts** (recommended)
   - dev account for development
   - prod account for production
   - Prevents accidental production changes

2. **Tag All Resources**
   ```yaml
   Tags:
     - Key: Environment
       Value: Development
     - Key: Project
       Value: Reflex
     - Key: CostCenter
       Value: Engineering
   ```

3. **Naming Convention**
   ```
   reflex-dev-*         # Development
   reflex-staging-*     # Staging
   reflex-prod-*        # Production
   ```

### Deployment Best Practices

1. **Always Test in Dev First**
   ```bash
   dev → staging → production
   ```

2. **Use Blue/Green for Production**
   - Zero downtime
   - Easy rollback
   - Safe testing

3. **Monitor Deployments**
   - Watch CloudWatch metrics
   - Set up alarms
   - Use CloudWatch Logs

4. **Gradual Rollout**
   - Start with 10-20% traffic
   - Monitor for 5-10 minutes
   - Complete rollout if healthy

### Security Best Practices

1. **Different Credentials per Environment**
   - Separate database passwords
   - Different AWS credentials
   - Rotate secrets regularly

2. **Enable Encryption**
   - RDS encryption at rest
   - ALB HTTPS only (production)
   - Secrets Manager for credentials

3. **Network Isolation**
   - Private subnets for databases
   - Security groups with minimal access
   - VPC flow logs enabled

### Monitoring Best Practices

1. **CloudWatch Alarms**
   ```bash
   # CPU > 80%
   # Memory > 80%
   # 5xx errors > 10
   # Unhealthy targets > 0
   ```

2. **Log Aggregation**
   ```bash
   # All logs in CloudWatch
   # 7-day retention (production)
   # 3-day retention (development)
   ```

3. **Dashboards**
   - Service health
   - Deployment status
   - Cost tracking

---

## Quick Reference

### Deploy Development

```bash
aws cloudformation create-stack \
  --stack-name reflex-dev \
  --template-body file://ecs-reflex-development.yaml \
  --parameters ParameterKey=ReflexImage,ParameterValue=<image> \
  --capabilities CAPABILITY_IAM
```

### Deploy Production (Blue/Green)

```bash
aws cloudformation create-stack \
  --stack-name reflex-production \
  --template-body file://ecs-reflex-bluegreen.yaml \
  --parameters ParameterKey=ReflexImage,ParameterValue=<image> \
  --capabilities CAPABILITY_IAM
```

### Blue/Green Deployment

```bash
./scripts/bluegreen-deploy.sh deploy <image-uri>
```

### Update Development

```bash
aws ecs update-service \
  --cluster reflex-dev-Cluster \
  --service reflex-dev-reflex-service \
  --force-new-deployment
```

### Monitor Blue/Green

```bash
./scripts/bluegreen-deploy.sh status
```

### Rollback

```bash
./scripts/bluegreen-deploy.sh stop
```

---

## Summary

✅ **Development**: Cost-optimized for testing (~$31/month)
✅ **Production**: High-availability with Blue/Green (~$108/month)
✅ **Blue/Green**: Zero-downtime deployments with automatic rollback
✅ **CI/CD**: Fully automated via GitHub Actions
✅ **Cost Savings**: Multiple optimization strategies available

You now have a complete multi-environment setup with safe, automated deployments! 🚀
