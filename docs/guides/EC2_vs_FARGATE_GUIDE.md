# ECS EC2 vs Fargate: Complete Comparison Guide

This directory contains two CloudFormation templates for running Docker containers on AWS ECS:

1. **ecs-cloudformation.yaml** - Fargate (Serverless)
2. **ecs-ec2-cloudformation.yaml** - EC2 (Traditional)

## Quick Decision Guide

### Choose **Fargate** if you want:
- ✅ Zero server management
- ✅ Quick prototypes/MVP
- ✅ Variable or unpredictable workloads
- ✅ Simple architecture
- ✅ Pay-per-use pricing
- ✅ Maximum security isolation

### Choose **EC2** if you want:
- ✅ Lower cost for 24/7 workloads
- ✅ GPU or specialized hardware
- ✅ Spot instances (up to 90% savings)
- ✅ Reserved instances (up to 72% savings)
- ✅ Full control over instances
- ✅ Host-level access

---

## Feature Comparison

| Feature | Fargate | EC2 |
|---------|---------|-----|
| **Management** | Fully managed | Self-managed |
| **Infrastructure** | Serverless | EC2 instances |
| **Pricing Model** | Per task (vCPU/memory/second) | Per instance (hourly) |
| **Startup Time** | 1-2 minutes | 3-5 minutes |
| **Scaling** | Automatic | ASG + Capacity Provider |
| **SSH Access** | None | Optional |
| **Spot Instances** | Limited support | Full support |
| **Reserved Instances** | Not applicable | Up to 72% savings |
| **GPU Support** | No | Yes |
| **Networking** | awsvpc only | bridge, host, awsvpc |
| **Task Isolation** | Stronger | Standard |
| **Capacity Planning** | Not needed | Required |
| **Patching** | AWS handles it | You handle it |

---

## EC2 Template Features

The EC2 template includes additional capabilities:

### 1. **EC2 Instance Management**
- Auto Scaling Group for automatic instance scaling
- Launch Template with ECS-optimized AMI
- Capacity Provider for intelligent scaling
- Multi-region AMI mapping

### 2. **Cost Optimization**
- **Spot Instances**: Up to 90% savings for fault-tolerant workloads
- **Reserved Instances**: Purchase separately for sustained workloads
- **Mixed instances**: Combine On-Demand and Spot

### 3. **Auto-Scaling (Multiple Levels)**
- **Instance-level**: ASG scales EC2 instances based on capacity
- **Service-level**: ECS service scales containers
- **CPU-based**: Auto-scale at 70% CPU utilization
- **Memory-based**: Auto-scale at 70% memory utilization

### 4. **SSH Access**
- Optional SSH access for debugging
- Specify KeyPair name in parameters
- Security group pre-configured

### 5. **Network Mode**
- Uses `bridge` mode (more efficient for EC2)
- Dynamic port mapping (32768-65535)
- Can run more containers per instance

---

## Deployment Examples

### Deploy Fargate (Serverless)

```bash
# Simple HTTP deployment
aws cloudformation create-stack \
  --stack-name my-fargate-app \
  --template-body file://ecs-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=ContainerPort,ParameterValue=80 \
    ParameterKey=DesiredCount,ParameterValue=2 \
  --capabilities CAPABILITY_IAM

# With HTTPS
aws cloudformation create-stack \
  --stack-name my-fargate-app \
  --template-body file://ecs-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=CertificateArn,ParameterValue=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx \
  --capabilities CAPABILITY_IAM
```

### Deploy EC2 (On-Demand Instances)

```bash
# Basic EC2 deployment
aws cloudformation create-stack \
  --stack-name my-ec2-app \
  --template-body file://ecs-ec2-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=ContainerPort,ParameterValue=80 \
    ParameterKey=InstanceType,ParameterValue=t3.medium \
    ParameterKey=MinClusterSize,ParameterValue=2 \
    ParameterKey=MaxClusterSize,ParameterValue=6 \
    ParameterKey=DesiredClusterSize,ParameterValue=2 \
  --capabilities CAPABILITY_IAM

# With SSH access
aws cloudformation create-stack \
  --stack-name my-ec2-app \
  --template-body file://ecs-ec2-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=KeyPairName,ParameterValue=my-keypair \
    ParameterKey=InstanceType,ParameterValue=t3.medium \
  --capabilities CAPABILITY_IAM
```

### Deploy EC2 with Spot Instances (90% Savings!)

```bash
aws cloudformation create-stack \
  --stack-name my-spot-app \
  --template-body file://ecs-ec2-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=UseSpotInstances,ParameterValue=true \
    ParameterKey=InstanceType,ParameterValue=t3.medium \
    ParameterKey=MinClusterSize,ParameterValue=2 \
    ParameterKey=MaxClusterSize,ParameterValue=10 \
  --capabilities CAPABILITY_IAM
```

### Deploy EC2 with HTTPS + Custom Domain

```bash
aws cloudformation create-stack \
  --stack-name my-secure-app \
  --template-body file://ecs-ec2-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=myapp:latest \
    ParameterKey=CertificateArn,ParameterValue=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx \
    ParameterKey=DomainName,ParameterValue=app.example.com \
    ParameterKey=HostedZoneId,ParameterValue=Z1234567890ABC \
    ParameterKey=InstanceType,ParameterValue=t3.large \
  --capabilities CAPABILITY_IAM
```

---

## Cost Comparison Examples

### Example 1: Small API (2 containers, 24/7)

**Fargate:**
- 2 tasks × 0.25 vCPU, 0.5 GB
- Cost: ~$14/month (tasks) + $16/month (ALB) = **$30/month**

**EC2 On-Demand:**
- 1 × t3.small (2 vCPU, 2 GB) running 24/7
- Cost: ~$15/month (instance) + $16/month (ALB) = **$31/month**
- Can run ~4 small containers

**EC2 Spot:**
- 1 × t3.small Spot instance
- Cost: ~$4/month (instance) + $16/month (ALB) = **$20/month** ✅ Cheapest

**Winner**: Spot instances, but Fargate is simpler

---

### Example 2: Medium App (10 containers, 24/7)

**Fargate:**
- 10 tasks × 0.5 vCPU, 1 GB
- Cost: ~$146/month (tasks) + $16/month (ALB) = **$162/month**

**EC2 On-Demand:**
- 2 × t3.medium (2 vCPU, 4 GB each) = 4 vCPU, 8 GB total
- Cost: ~$60/month (instances) + $16/month (ALB) = **$76/month** ✅ Cheaper

**EC2 Reserved (1-year):**
- 2 × t3.medium reserved
- Cost: ~$25/month (instances) + $16/month (ALB) = **$41/month** ✅ Cheapest

**EC2 Spot:**
- 2 × t3.medium Spot
- Cost: ~$15/month (instances) + $16/month (ALB) = **$31/month** ✅ Best value

**Winner**: Reserved or Spot EC2

---

### Example 3: Variable Load (2-20 containers, spiky traffic)

**Fargate:**
- Scales automatically
- Average 6 tasks × 0.5 vCPU, 1 GB
- Cost: ~$88/month (tasks) + $16/month (ALB) = **$104/month** ✅ Best

**EC2 On-Demand:**
- Need to provision for peak (20 containers)
- 4 × t3.medium instances
- Cost: ~$120/month (instances) + $16/month (ALB) = **$136/month**
- Underutilized most of the time

**Winner**: Fargate (pay only for what you use)

---

## EC2 Instance Type Recommendations

### Development/Testing
- **t3.micro** - 2 vCPU, 1 GB - $7.50/month - 1-2 small containers
- **t3.small** - 2 vCPU, 2 GB - $15/month - 2-4 small containers

### Production (General Purpose)
- **t3.medium** - 2 vCPU, 4 GB - $30/month - 4-8 containers
- **t3.large** - 2 vCPU, 8 GB - $60/month - 8-16 containers
- **m5.large** - 2 vCPU, 8 GB - $70/month - Better performance

### CPU-Intensive
- **c5.large** - 2 vCPU, 4 GB - $62/month - Optimized for CPU
- **c5.xlarge** - 4 vCPU, 8 GB - $124/month - High CPU workloads

### Memory-Intensive
- **r5.large** - 2 vCPU, 16 GB - $91/month - Optimized for memory
- **r5.xlarge** - 4 vCPU, 32 GB - $182/month - Very high memory

---

## Spot Instances Deep Dive

### What are Spot Instances?
- Unused EC2 capacity sold at up to 90% discount
- Can be interrupted with 2-minute warning
- Perfect for fault-tolerant workloads

### When to Use Spot:
- ✅ Batch processing jobs
- ✅ Stateless web applications
- ✅ CI/CD workers
- ✅ Data processing pipelines
- ✅ Development environments

### When NOT to Use Spot:
- ❌ Databases
- ❌ Stateful applications without redundancy
- ❌ Real-time processing requiring guaranteed capacity
- ❌ Single-instance deployments

### Spot Best Practices:
1. Run at least 2 instances for redundancy
2. Use multiple instance types (capacity-optimized strategy)
3. Handle interruption notices gracefully
4. Combine with On-Demand for critical workloads

---

## Auto-Scaling Configuration

### Fargate Auto-Scaling
Only scales tasks based on metrics:
```yaml
# Manual configuration needed (not in basic template)
- Target: 70% CPU utilization
- Min tasks: 2
- Max tasks: 10
```

### EC2 Auto-Scaling (Two Levels)

**Level 1: Instance Scaling**
```yaml
MinClusterSize: 2          # Minimum EC2 instances
MaxClusterSize: 10         # Maximum EC2 instances
DesiredClusterSize: 2      # Starting instances
TargetCapacity: 80%        # Keep 80% of capacity available
```

**Level 2: Task Scaling** (Included in template)
```yaml
CPU Target: 70%            # Scale at 70% CPU
Memory Target: 70%         # Scale at 70% memory
Min Tasks: 2               # Minimum containers
Max Tasks: 10              # Maximum containers
```

How it works:
1. Tasks scale up when CPU/memory hits 70%
2. If no capacity on instances, ASG adds more instances
3. When load decreases, tasks scale down first
4. Empty instances terminate after cooldown

---

## SSH Access to EC2 Instances

### Enable SSH Access:
```bash
# Deploy with SSH enabled
aws cloudformation create-stack \
  --stack-name my-app \
  --template-body file://ecs-ec2-cloudformation.yaml \
  --parameters \
    ParameterKey=KeyPairName,ParameterValue=my-existing-keypair \
  --capabilities CAPABILITY_IAM
```

### Connect to Instance:
```bash
# Find instance IP
aws ec2 describe-instances \
  --filters "Name=tag:Cluster,Values=my-app-Cluster" \
  --query 'Reservations[*].Instances[*].[PublicIpAddress]' \
  --output text

# SSH into instance
ssh -i ~/.ssh/my-keypair.pem ec2-user@<instance-ip>

# View running containers
docker ps

# View ECS agent logs
sudo cat /var/log/ecs/ecs-agent.log

# View ECS config
cat /etc/ecs/ecs.config
```

### Security Warning:
The template allows SSH from 0.0.0.0/0 (anywhere). In production:
1. Restrict to your IP address
2. Use AWS Systems Manager Session Manager instead
3. Or remove SSH access entirely

---

## Migration Path

### From Fargate to EC2:
1. Deploy EC2 stack with same parameters
2. Update DNS/Route53 to point to new ALB
3. Delete Fargate stack after verification

### From EC2 to Fargate:
1. Deploy Fargate stack
2. Copy task definition settings
3. Switch traffic to Fargate ALB
4. Terminate EC2 stack

---

## Monitoring and Debugging

### CloudWatch Metrics

**Fargate:**
- CPU/Memory utilization per task
- Task count
- Network metrics

**EC2 (Additional):**
- Instance CPU/Memory
- ASG metrics
- Capacity provider utilization
- Instance health

### Logging

Both templates use CloudWatch Logs:
```bash
# View container logs
aws logs tail /ecs/<stack-name> --follow

# View specific task
aws logs tail /ecs/<stack-name> --filter-pattern "task-id"
```

### SSH Debugging (EC2 Only)
```bash
# SSH into instance
ssh -i keypair.pem ec2-user@<instance-ip>

# Check ECS agent status
sudo systemctl status ecs

# View docker containers
docker ps

# View container logs
docker logs <container-id>

# Restart ECS agent
sudo systemctl restart ecs
```

---

## Common Use Cases

### Fargate Perfect For:
1. **Microservices APIs** - Scale each service independently
2. **Scheduled Jobs** - Run and shut down automatically
3. **CI/CD Agents** - Spin up on demand
4. **Prototypes** - Quick deployment without infrastructure
5. **Unpredictable Traffic** - Pay only for actual usage

### EC2 Perfect For:
1. **Long-running Applications** - 24/7 workloads
2. **GPU Workloads** - Machine learning inference
3. **High-density** - Many small containers
4. **Batch Processing** - Use Spot instances
5. **Cost-sensitive** - Reserved instances for predictable loads
6. **Custom Requirements** - Specific kernel modules, networking

---

## Summary

### Use Fargate when:
- You want simplicity and managed infrastructure
- Workload is variable or unpredictable
- Team is small or prefers to focus on application code
- Quick time-to-market is priority

### Use EC2 when:
- Running sustained 24/7 workloads (cost optimization)
- Need Spot instances for fault-tolerant applications
- Require GPU or specialized hardware
- Want maximum control and customization
- Can invest time in infrastructure management

### Hybrid Approach:
Many organizations use both:
- **Fargate**: For variable, stateless workloads
- **EC2**: For steady-state, cost-optimized workloads
- **Spot**: For batch processing and non-critical tasks

---

## Next Steps

1. **Start with Fargate** for simplicity
2. **Monitor costs** for 30 days
3. **Switch to EC2** if sustained load makes it cheaper
4. **Consider Spot** for non-critical workloads
5. **Use Reserved Instances** for predictable workloads

Both templates are production-ready with HTTPS, auto-scaling, and monitoring!
