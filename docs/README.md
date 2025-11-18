# AWS ECS CloudFormation Setup Guide

This CloudFormation template creates a complete AWS ECS infrastructure with Docker container support, including HTTPS capabilities.

## Features

- ECS Fargate cluster (serverless container orchestration)
- Application Load Balancer with HTTP and HTTPS support
- VPC with multi-AZ setup for high availability
- CloudWatch Logs integration
- Optional Route53 DNS configuration
- Auto-scaling capability

## HTTPS Support

The template now includes full HTTPS support with the following features:

### 1. SSL/TLS Certificate (Required for HTTPS)

You need an AWS Certificate Manager (ACM) certificate. Here's how to get one:

```bash
# Request a certificate via AWS CLI
aws acm request-certificate \
  --domain-name yourdomain.com \
  --validation-method DNS \
  --region us-east-1
```

Or via AWS Console:
1. Go to AWS Certificate Manager
2. Click "Request a certificate"
3. Enter your domain name (e.g., `example.com` or `*.example.com` for wildcard)
4. Choose DNS validation (recommended) or Email validation
5. Complete the validation process
6. Copy the certificate ARN

### 2. HTTP to HTTPS Redirect

When a certificate is provided:
- All HTTP traffic (port 80) automatically redirects to HTTPS (port 443)
- Uses 301 permanent redirect for SEO benefits
- No action required from users

### 3. Modern TLS Policy

The template uses `ELBSecurityPolicy-TLS13-1-2-2021-06`:
- Supports TLS 1.2 and TLS 1.3
- Strong cipher suites only
- Meets modern security standards

### 4. Route53 Integration (Optional)

Automatically creates DNS records pointing to your load balancer.

## Deployment Options

### Option 1: HTTP Only (No Certificate)

```bash
aws cloudformation create-stack \
  --stack-name my-ecs-app \
  --template-body file://ecs-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=ContainerPort,ParameterValue=80 \
  --capabilities CAPABILITY_IAM
```

### Option 2: HTTPS with Certificate

```bash
aws cloudformation create-stack \
  --stack-name my-ecs-app \
  --template-body file://ecs-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=ContainerPort,ParameterValue=80 \
    ParameterKey=CertificateArn,ParameterValue=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx \
  --capabilities CAPABILITY_IAM
```

### Option 3: HTTPS with Custom Domain

```bash
aws cloudformation create-stack \
  --stack-name my-ecs-app \
  --template-body file://ecs-cloudformation.yaml \
  --parameters \
    ParameterKey=ContainerImage,ParameterValue=nginx:latest \
    ParameterKey=ContainerPort,ParameterValue=80 \
    ParameterKey=CertificateArn,ParameterValue=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx \
    ParameterKey=DomainName,ParameterValue=app.yourdomain.com \
    ParameterKey=HostedZoneId,ParameterValue=Z1234567890ABC \
  --capabilities CAPABILITY_IAM
```

## ECS Launch Types: Fargate vs EC2

### Fargate (Default in this template)

**What it is:**
- Serverless compute engine for containers
- AWS manages the underlying infrastructure
- You only specify CPU/memory requirements

**Pros:**
- No server management required
- No EC2 instances to patch or maintain
- Pay only for resources your containers use
- Automatic scaling without managing instances
- Better security isolation (each task gets its own kernel)
- Simplified operations

**Cons:**
- Higher cost per vCPU/GB compared to EC2
- Less customization of underlying infrastructure
- Limited to specific CPU/memory combinations
- Cannot use GPU instances
- No access to the host operating system

**Best for:**
- Microservices and APIs
- Batch processing jobs
- Applications with variable load
- Teams wanting to focus on apps, not infrastructure
- Proof of concepts and prototypes

**Pricing Example:**
- 0.25 vCPU, 0.5 GB memory: ~$0.01/hour
- Resources charged per second (1-minute minimum)

### EC2 Launch Type

**What it is:**
- Containers run on EC2 instances you manage
- You provision and maintain the EC2 cluster
- Full control over instance types and configuration

**Pros:**
- Lower cost for sustained workloads (especially with Reserved/Spot instances)
- More instance type choices (GPU, ARM, specialized hardware)
- Can use EC2 Spot instances for significant savings (up to 90%)
- Access to host filesystem and networking
- Better for very large-scale deployments
- Can optimize instance sizing

**Cons:**
- Must manage EC2 instances (patching, monitoring, scaling)
- Need to configure Auto Scaling Groups
- More complex architecture
- Pay for instances even if containers aren't fully utilizing them
- Requires capacity planning

**Best for:**
- Long-running, consistent workloads
- Applications requiring specific hardware (GPUs, FPGAs)
- Very large-scale deployments (1000+ containers)
- Workloads needing host-level access
- Cost optimization with Reserved/Spot instances
- Batch processing with Spot instances

**Pricing Example:**
- t3.medium: ~$0.04/hour (can run ~4 small containers)
- Spot instances: Up to 90% savings
- Reserved instances: Up to 72% savings

### Quick Comparison Table

| Feature | Fargate | EC2 |
|---------|---------|-----|
| Server Management | None | Full |
| Scaling | Automatic | Manual (via ASG) |
| Cost (variable load) | Lower | Higher |
| Cost (sustained load) | Higher | Lower |
| Startup Time | Faster | Slower |
| Security Isolation | Better | Good |
| GPU Support | No | Yes |
| Spot Instances | Limited | Full support |
| Learning Curve | Easy | Moderate |

### When to Switch from Fargate to EC2

Consider EC2 if:
1. Running 24/7 workloads where Reserved Instances would be cheaper
2. Need GPU or specialized hardware
3. Want to use Spot instances for batch processing
4. Require host-level access or kernel modifications
5. Running very large scale (cost optimization matters)
6. Need specific networking configurations

### How to Convert This Template to EC2

To use EC2 instead of Fargate, you would need to:

1. Remove `RequiresCompatibilities: FARGATE` from TaskDefinition
2. Change `LaunchType: FARGATE` to `LaunchType: EC2` in ECSService
3. Add EC2 instance resources:
   - Launch Template or Launch Configuration
   - Auto Scaling Group
   - EC2 Instance Profile with ECS permissions
4. Install ECS agent on instances (via user data)
5. Configure instance networking

Would you like me to create an EC2 version of this template?

## Stack Outputs

After deployment, you'll get:

- `LoadBalancerURL`: Direct URL to access your application
- `CustomDomainURL`: Your custom domain (if configured)
- `ClusterName`: ECS cluster name for CLI operations
- `ServiceName`: ECS service name for updates
- `VPCId`: VPC identifier for network configuration

## Updating Your Application

To deploy a new container image:

```bash
# Update the service to use a new image
aws ecs update-service \
  --cluster <ClusterName> \
  --service <ServiceName> \
  --force-new-deployment
```

## Monitoring

- CloudWatch Logs: `/ecs/<StackName>`
- Container Insights: Enabled by default
- Load Balancer metrics: Available in CloudWatch

## Cost Estimation

For a minimal setup (2 tasks, 0.25 vCPU, 0.5 GB each):
- Fargate: ~$15-20/month
- Data transfer: Variable
- Load Balancer: ~$16/month
- **Total: ~$30-40/month**

## Security Notes

- HTTPS uses TLS 1.2+ only
- Security groups restrict traffic appropriately
- Container insights enabled for monitoring
- Tasks use IAM roles for AWS service access
- No SSH access required (Fargate)

## Troubleshooting

1. **Certificate errors**: Ensure certificate is in the same region as the stack
2. **Tasks not starting**: Check CloudWatch logs for container errors
3. **Health check failures**: Verify container responds on the specified port
4. **DNS not resolving**: Wait a few minutes for Route53 propagation
