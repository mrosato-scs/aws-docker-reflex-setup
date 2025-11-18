# Reflex Multi-App Deployment Guide

Complete guide for deploying Reflex applications with Docker and AWS ECS. This setup supports running multiple Reflex apps on a single instance with proper database and caching support.

## Table of Contents
1. [Local Development Setup](#local-development-setup)
2. [Building Docker Images](#building-docker-images)
3. [AWS Deployment](#aws-deployment)
4. [Multi-App Architecture](#multi-app-architecture)
5. [Database Configuration](#database-configuration)
6. [Production Best Practices](#production-best-practices)

---

## Local Development Setup

### Prerequisites
- Docker and Docker Compose installed
- Python 3.11+
- Reflex installed (`pip install reflex`)

### Project Structure for Multiple Apps

```
your-project/
├── app1/
│   ├── __init__.py
│   ├── app1.py          # Main Reflex app
│   └── components/
├── app2/
│   ├── __init__.py
│   ├── app2.py          # Another Reflex app
│   └── components/
├── shared/
│   ├── __init__.py
│   ├── components/      # Shared components
│   └── utils/           # Shared utilities
├── main.py              # Entry point that runs all apps
├── requirements.txt
├── Dockerfile.reflex
├── docker-compose.yml
└── rxconfig.py
```

### Create Main Entry Point (`main.py`)

```python
"""
Main entry point for multiple Reflex applications.
This file orchestrates running multiple apps on different routes.
"""
import reflex as rx
from app1.app1 import app as app1
from app2.app2 import app as app2

# Configuration for multi-app setup
class MultiAppConfig:
    """Configuration for running multiple Reflex apps"""

    apps = [
        {
            "name": "app1",
            "app": app1,
            "route": "/app1",
        },
        {
            "name": "app2",
            "app": app2,
            "route": "/app2",
        }
    ]

# Main app that routes to sub-apps
def index() -> rx.Component:
    """Landing page showing all available apps"""
    return rx.container(
        rx.heading("Reflex Multi-App Platform", size="9"),
        rx.text("Select an application:"),
        rx.vstack(
            rx.link(
                rx.button("App 1", size="3"),
                href="/app1"
            ),
            rx.link(
                rx.button("App 2", size="3"),
                href="/app2"
            ),
            spacing="4",
        ),
        padding="4em",
    )

# Create main app
app = rx.App()
app.add_page(index, route="/")

# Add sub-apps with their routes
for app_config in MultiAppConfig.apps:
    app.add_page(
        app_config["app"],
        route=app_config["route"]
    )
```

### Create `requirements.txt`

```txt
reflex>=0.4.0
redis>=5.0.0
psycopg2-binary>=2.9.9
sqlalchemy>=2.0.0
python-dotenv>=1.0.0
```

### Test Locally with Docker Compose

```bash
# Start all services (Reflex, Redis, PostgreSQL)
docker-compose up -d

# View logs
docker-compose logs -f reflex-app

# Access your app
open http://localhost:8000

# Stop services
docker-compose down
```

---

## Building Docker Images

### Step 1: Create Optimized Dockerfile

The `Dockerfile.reflex` uses multi-stage builds:
- **Stage 1**: Build frontend assets with Node.js
- **Stage 2**: Production runtime with minimal dependencies

### Step 2: Build the Image

```bash
# Build the image
docker build -f Dockerfile.reflex -t my-reflex-app:latest .

# Test locally
docker run -p 8000:8000 my-reflex-app:latest

# View running containers
docker ps
```

### Step 3: Push to Amazon ECR

```bash
# Create ECR repository
aws ecr create-repository --repository-name my-reflex-app

# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin \
  <account-id>.dkr.ecr.us-east-1.amazonaws.com

# Tag image
docker tag my-reflex-app:latest \
  <account-id>.dkr.ecr.us-east-1.amazonaws.com/my-reflex-app:latest

# Push image
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/my-reflex-app:latest
```

---

## AWS Deployment

### Architecture Overview

The CloudFormation template creates:

```
┌─────────────────────────────────────────────────┐
│  Application Load Balancer (HTTPS)              │
│  - Port 80 → 443 redirect                       │
│  - Port 443 → Reflex containers                 │
└─────────────────┬───────────────────────────────┘
                  │
    ┌─────────────┴─────────────┐
    │                           │
┌───▼────┐                 ┌───▼────┐
│ Reflex │                 │ Reflex │
│  Task  │                 │  Task  │
│        │                 │        │
└───┬────┘                 └───┬────┘
    │                           │
    └─────────┬─────────────────┘
              │
    ┌─────────┴─────────┐
    │                   │
┌───▼────┐         ┌───▼────────┐
│ Redis  │         │ PostgreSQL │
│ Cache  │         │ Database   │
└────────┘         └────────────┘
```

### Deploy to AWS

```bash
# Deploy with basic configuration
aws cloudformation create-stack \
  --stack-name reflex-production \
  --template-body file://ecs-reflex-cloudformation.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=<account-id>.dkr.ecr.us-east-1.amazonaws.com/my-reflex-app:latest \
    ParameterKey=DBPassword,ParameterValue=SuperSecurePassword123! \
  --capabilities CAPABILITY_IAM

# Deploy with HTTPS and custom domain
aws cloudformation create-stack \
  --stack-name reflex-production \
  --template-body file://ecs-reflex-cloudformation.yaml \
  --parameters \
    ParameterKey=ReflexImage,ParameterValue=<account-id>.dkr.ecr.us-east-1.amazonaws.com/my-reflex-app:latest \
    ParameterKey=CertificateArn,ParameterValue=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx \
    ParameterKey=DomainName,ParameterValue=app.yourdomain.com \
    ParameterKey=HostedZoneId,ParameterValue=Z1234567890ABC \
    ParameterKey=DBPassword,ParameterValue=SuperSecurePassword123! \
    ParameterKey=DesiredCount,ParameterValue=2 \
  --capabilities CAPABILITY_IAM

# Check deployment status
aws cloudformation describe-stacks \
  --stack-name reflex-production \
  --query 'Stacks[0].StackStatus'

# Get outputs
aws cloudformation describe-stacks \
  --stack-name reflex-production \
  --query 'Stacks[0].Outputs'
```

### Update Deployment (New Version)

```bash
# 1. Build and push new image
docker build -f Dockerfile.reflex -t my-reflex-app:v2 .
docker tag my-reflex-app:v2 <account-id>.dkr.ecr.us-east-1.amazonaws.com/my-reflex-app:v2
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/my-reflex-app:v2

# 2. Update ECS service to use new image
aws ecs update-service \
  --cluster reflex-production-Cluster \
  --service reflex-production-reflex-service \
  --force-new-deployment

# 3. Monitor deployment
aws ecs describe-services \
  --cluster reflex-production-Cluster \
  --services reflex-production-reflex-service
```

---

## Multi-App Architecture

### Routing Strategy

Reflex supports multiple apps in a single deployment:

#### Option 1: Subdomain-based (Recommended)

```python
# Configure in rxconfig.py
config = rx.Config(
    app_name="platform",
    api_url="https://api.yourdomain.com",
)

# Deploy each app with subdomain
# app1.yourdomain.com → app1
# app2.yourdomain.com → app2
```

Setup in CloudFormation:
- Create multiple listener rules
- Route based on Host header
- Each subdomain maps to different app route

#### Option 2: Path-based

```python
# main.py
app = rx.App()

# Mount apps on different paths
app.add_page(app1_index, route="/app1")
app.add_page(app2_index, route="/app2")
app.add_page(app3_index, route="/app3")

# Single domain: yourdomain.com/app1, yourdomain.com/app2
```

#### Option 3: Separate ECS Services

Deploy each app as separate ECS service:
```bash
# Deploy app1
aws cloudformation create-stack --stack-name app1 ...

# Deploy app2
aws cloudformation create-stack --stack-name app2 ...

# Each gets its own resources
```

### Shared State Management

Use Redis for cross-app state:

```python
import reflex as rx
import redis

# Shared Redis connection
redis_client = redis.from_url(
    "redis://redis-endpoint:6379/0"
)

class SharedState(rx.State):
    """State shared across multiple apps"""

    def set_global_config(self, key: str, value: str):
        redis_client.set(f"global:{key}", value)

    def get_global_config(self, key: str) -> str:
        return redis_client.get(f"global:{key}")
```

---

## Database Configuration

### Using PostgreSQL (Recommended for Production)

```python
# In your Reflex app
import sqlalchemy as sa
from sqlalchemy.orm import sessionmaker

# Database URL from environment
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql://user:pass@host:5432/dbname"
)

engine = sa.create_engine(DATABASE_URL)
SessionLocal = sessionmaker(bind=engine)

class User(rx.Model, table=True):
    """User model stored in PostgreSQL"""
    username: str
    email: str
```

### Database Migrations with Alembic

```bash
# Install alembic
pip install alembic

# Initialize
alembic init migrations

# Create migration
alembic revision --autogenerate -m "Initial schema"

# Apply migration
alembic upgrade head
```

Add to Dockerfile:
```dockerfile
# Run migrations on startup
CMD ["sh", "-c", "alembic upgrade head && reflex run --env prod"]
```

### Using SQLite (Development Only)

```python
# Simple SQLite for testing
DATABASE_URL = "sqlite:///./reflex.db"
```

---

## Production Best Practices

### 1. Environment Variables

Never hardcode secrets. Use environment variables:

```python
import os

class Config:
    DATABASE_URL = os.getenv("DATABASE_URL")
    REDIS_URL = os.getenv("REDIS_URL")
    SECRET_KEY = os.getenv("SECRET_KEY")
    DEBUG = os.getenv("DEBUG", "false").lower() == "true"
```

Store in AWS Secrets Manager or SSM Parameter Store.

### 2. Logging

Configure structured logging:

```python
import logging

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)

logger = logging.getLogger(__name__)

class MyState(rx.State):
    def handle_action(self):
        logger.info("Action started", extra={"user": self.user_id})
        # ... logic
        logger.info("Action completed")
```

View logs in CloudWatch:
```bash
aws logs tail /ecs/reflex-production --follow
```

### 3. Monitoring

Add health check endpoint:

```python
def health_check() -> rx.Component:
    """Health check for load balancer"""
    return rx.text("OK")

app.add_page(health_check, route="/health")
```

Configure CloudWatch alarms:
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
  --comparison-operator GreaterThanThreshold
```

### 4. Auto-Scaling

Add service auto-scaling:

```yaml
# Add to CloudFormation template
ServiceScalingTarget:
  Type: AWS::ApplicationAutoScaling::ScalableTarget
  Properties:
    MaxCapacity: 10
    MinCapacity: 2
    ResourceId: !Sub service/${ECSCluster}/${ReflexService.Name}
    ScalableDimension: ecs:service:DesiredCount
    ServiceNamespace: ecs

ServiceScalingPolicy:
  Type: AWS::ApplicationAutoScaling::ScalingPolicy
  Properties:
    PolicyType: TargetTrackingScaling
    TargetTrackingScalingPolicyConfiguration:
      PredefinedMetricSpecification:
        PredefinedMetricType: ECSServiceAverageCPUUtilization
      TargetValue: 70.0
```

### 5. Security Hardening

- ✅ Use HTTPS only (redirect HTTP to HTTPS)
- ✅ Enable VPC private subnets for database
- ✅ Use IAM roles (no hardcoded credentials)
- ✅ Enable CloudWatch Container Insights
- ✅ Regular security updates
- ✅ Restrict security group rules

### 6. Backup Strategy

```bash
# Automated RDS backups (enabled in template)
# Retention: 7 days
# Backup window: 03:00-04:00 UTC

# Manual snapshot
aws rds create-db-snapshot \
  --db-instance-identifier reflex-production-postgres \
  --db-snapshot-identifier reflex-backup-$(date +%Y%m%d)
```

### 7. CI/CD Pipeline

GitHub Actions workflow:

```yaml
# .github/workflows/deploy.yml
name: Deploy to AWS

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3

      - name: Configure AWS credentials
        uses: aws-actions/configure-aws-credentials@v2
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: us-east-1

      - name: Login to Amazon ECR
        id: login-ecr
        uses: aws-actions/amazon-ecr-login@v1

      - name: Build and push Docker image
        env:
          ECR_REGISTRY: ${{ steps.login-ecr.outputs.registry }}
          IMAGE_TAG: ${{ github.sha }}
        run: |
          docker build -f Dockerfile.reflex -t $ECR_REGISTRY/my-reflex-app:$IMAGE_TAG .
          docker push $ECR_REGISTRY/my-reflex-app:$IMAGE_TAG

      - name: Deploy to ECS
        run: |
          aws ecs update-service \
            --cluster reflex-production-Cluster \
            --service reflex-production-reflex-service \
            --force-new-deployment
```

---

## Cost Optimization

### Estimated Monthly Costs

**Small Setup (2 tasks):**
- Fargate: $30-40/month
- RDS db.t3.micro: $15/month
- ElastiCache t3.micro: $15/month
- ALB: $16/month
- NAT Gateway: $32/month
- **Total: ~$108-120/month**

**Medium Setup (4 tasks):**
- Fargate: $60-80/month
- RDS db.t3.small: $30/month
- ElastiCache t3.small: $30/month
- ALB: $16/month
- NAT Gateway: $32/month
- **Total: ~$168-188/month**

### Cost Reduction Tips

1. **Use EC2 instead of Fargate** (if running 24/7)
2. **Use SQLite** (development only, not production)
3. **Remove NAT Gateway** (if apps don't need outbound internet)
4. **Use RDS Reserved Instances** (up to 60% savings)
5. **Use ElastiCache Reserved Nodes** (up to 55% savings)

---

## Troubleshooting

### Container Won't Start

```bash
# Check ECS service events
aws ecs describe-services \
  --cluster reflex-production-Cluster \
  --services reflex-production-reflex-service

# View container logs
aws logs tail /ecs/reflex-production --follow

# Check task status
aws ecs describe-tasks \
  --cluster reflex-production-Cluster \
  --tasks <task-arn>
```

### Database Connection Issues

```bash
# Test from container
docker exec -it <container> bash
psql -h <db-endpoint> -U reflexadmin -d reflexdb

# Check security groups
aws ec2 describe-security-groups \
  --group-ids sg-xxxxx
```

### Performance Issues

```bash
# Check CPU/Memory metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=reflex-production-reflex-service \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-02T00:00:00Z \
  --period 3600 \
  --statistics Average
```

---

## Next Steps

1. ✅ Set up local development with docker-compose
2. ✅ Build and test Docker image
3. ✅ Push image to ECR
4. ✅ Deploy CloudFormation stack
5. ✅ Configure custom domain and HTTPS
6. ✅ Set up CI/CD pipeline
7. ✅ Configure monitoring and alerts
8. ✅ Implement backup strategy

Your Reflex multi-app platform is now production-ready! 🚀
