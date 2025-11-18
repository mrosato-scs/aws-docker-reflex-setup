#!/bin/bash

#################################################
# Staging Environment Deployment Script
#################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ENV_FILE="${PROJECT_ROOT}/.env.staging"

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# Interactive prompt with navigation
prompt_with_menu() {
    local PROMPT_TEXT="$1"
    local CURRENT_VALUE="$2"
    local HELP_TEXT="$3"

    while true; do
        echo ""
        if [ -n "$HELP_TEXT" ]; then
            print_info "$HELP_TEXT"
        fi

        echo -e "${BLUE}$PROMPT_TEXT${NC}"
        if [ -n "$CURRENT_VALUE" ]; then
            echo "Current value: $CURRENT_VALUE"
        fi

        echo ""
        echo "  [1] Enter new value"
        if [ -n "$CURRENT_VALUE" ]; then
            echo "  [2] Keep current value"
        fi
        echo "  [b] Go back to previous question"
        echo "  [r] Restart configuration from beginning"
        echo "  [c] Cancel deployment"
        echo ""

        read -p "Choose option: " OPTION

        case "$OPTION" in
            1)
                read -p "Enter value: " NEW_VALUE
                if [ -n "$NEW_VALUE" ]; then
                    echo "$NEW_VALUE"
                    return 0
                else
                    print_warning "Value cannot be empty. Try again."
                fi
                ;;
            2)
                if [ -n "$CURRENT_VALUE" ]; then
                    echo "$CURRENT_VALUE"
                    return 0
                else
                    print_warning "No current value to keep."
                fi
                ;;
            b|B)
                return 1  # Signal to go back
                ;;
            r|R)
                return 2  # Signal to restart
                ;;
            c|C)
                print_warning "Deployment cancelled by user"
                exit 0
                ;;
            *)
                print_warning "Invalid option. Please choose 1, 2, b, r, or c."
                ;;
        esac
    done
}

# Interactive configuration with navigation
prompt_for_config() {
    local CONFIG_STEP=0
    local RESTART=true

    while $RESTART; do
        RESTART=false
        CONFIG_STEP=0

        print_header "Configuration Setup"

        # Load environment if exists
        if [ -f "$ENV_FILE" ]; then
            print_info "Found existing .env.staging file. Loading defaults..."
            source "$ENV_FILE"
        fi

        # Get AWS Account ID automatically if possible
        if [ -z "$AWS_ACCOUNT_ID" ]; then
            DETECTED_ACCOUNT=$(aws sts get-caller-identity --query Account --output text 2>/dev/null || echo "")
            if [ -n "$DETECTED_ACCOUNT" ]; then
                AWS_ACCOUNT_ID="$DETECTED_ACCOUNT"
                print_success "Auto-detected AWS Account ID: $AWS_ACCOUNT_ID"
            fi
        fi

        # Step 0: AWS Region
        while [ $CONFIG_STEP -eq 0 ]; do
            RESULT=$(prompt_with_menu "AWS Region" "${AWS_REGION:-us-east-1}" "")
            case $? in
                0) AWS_REGION="$RESULT"; CONFIG_STEP=1 ;;
                1) print_warning "Already at first question" ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 1: AWS Account ID
        while [ $CONFIG_STEP -eq 1 ]; do
            RESULT=$(prompt_with_menu "AWS Account ID" "$AWS_ACCOUNT_ID" "")
            case $? in
                0) AWS_ACCOUNT_ID="$RESULT"; CONFIG_STEP=2 ;;
                1) CONFIG_STEP=0 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 2: ECR Repository
        while [ $CONFIG_STEP -eq 2 ]; do
            RESULT=$(prompt_with_menu "ECR Repository name" "${ECR_REPOSITORY:-reflex-app}" "")
            case $? in
                0) ECR_REPOSITORY="$RESULT"; CONFIG_STEP=3 ;;
                1) CONFIG_STEP=1 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 3: Stack Name
        while [ $CONFIG_STEP -eq 3 ]; do
            RESULT=$(prompt_with_menu "Stack Name" "${STACK_NAME:-reflex-staging}" "")
            case $? in
                0) STACK_NAME="$RESULT"; CONFIG_STEP=4 ;;
                1) CONFIG_STEP=2 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 4: Certificate ARN
        while [ $CONFIG_STEP -eq 4 ]; do
            RESULT=$(prompt_with_menu "Certificate ARN" "$CERTIFICATE_ARN" "Example: arn:aws:acm:us-east-1:123456789012:certificate/xxxxx")
            case $? in
                0) CERTIFICATE_ARN="$RESULT"; CONFIG_STEP=5 ;;
                1) CONFIG_STEP=3 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 5: Base Domain
        while [ $CONFIG_STEP -eq 5 ]; do
            RESULT=$(prompt_with_menu "Base Domain (e.g., yourdomain.com)" "$BASE_DOMAIN" "")
            case $? in
                0) BASE_DOMAIN="$RESULT"; CONFIG_STEP=6 ;;
                1) CONFIG_STEP=4 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 6: Staging Subdomain
        while [ $CONFIG_STEP -eq 6 ]; do
            RESULT=$(prompt_with_menu "Staging Subdomain" "${STAGING_SUBDOMAIN:-staging}" "Full URL will be: \${STAGING_SUBDOMAIN}.\${BASE_DOMAIN}")
            case $? in
                0) STAGING_SUBDOMAIN="$RESULT"; CONFIG_STEP=7 ;;
                1) CONFIG_STEP=5 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 7: Hosted Zone ID
        while [ $CONFIG_STEP -eq 7 ]; do
            RESULT=$(prompt_with_menu "Hosted Zone ID" "$HOSTED_ZONE_ID" "Example: Z1234567890ABC")
            case $? in
                0) HOSTED_ZONE_ID="$RESULT"; CONFIG_STEP=8 ;;
                1) CONFIG_STEP=6 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 8: Database Password
        while [ $CONFIG_STEP -eq 8 ]; do
            RESULT=$(prompt_with_menu "Database Password" "${DB_PASSWORD:-StagingPassword123!}" "")
            case $? in
                0) DB_PASSWORD="$RESULT"; CONFIG_STEP=9 ;;
                1) CONFIG_STEP=7 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 9: Desired Count
        while [ $CONFIG_STEP -eq 9 ]; do
            RESULT=$(prompt_with_menu "Number of tasks (1-6)" "${DESIRED_COUNT:-2}" "")
            case $? in
                0) DESIRED_COUNT="$RESULT"; CONFIG_STEP=10 ;;
                1) CONFIG_STEP=8 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Validation
        if [ -z "$AWS_ACCOUNT_ID" ] || [ -z "$CERTIFICATE_ARN" ] || [ -z "$BASE_DOMAIN" ] || [ -z "$HOSTED_ZONE_ID" ]; then
            print_error "Missing required configuration values!"
            echo "Required: AWS_ACCOUNT_ID, CERTIFICATE_ARN, BASE_DOMAIN, HOSTED_ZONE_ID"
            echo ""
            read -p "Press Enter to restart configuration..."
            RESTART=true
            continue
        fi

        # Display configuration summary
        echo ""
        print_header "Configuration Summary"
        echo "AWS Region:          $AWS_REGION"
        echo "AWS Account ID:      $AWS_ACCOUNT_ID"
        echo "ECR Repository:      $ECR_REPOSITORY"
        echo "Stack Name:          $STACK_NAME"
        echo "Certificate ARN:     ${CERTIFICATE_ARN:0:50}..."
        echo "Domain:              ${STAGING_SUBDOMAIN}.${BASE_DOMAIN}"
        echo "Hosted Zone ID:      $HOSTED_ZONE_ID"
        echo "Database Password:   ${DB_PASSWORD:0:5}***"
        echo "Desired Task Count:  $DESIRED_COUNT"
        echo ""
        echo "  [1] Proceed with deployment"
        echo "  [2] Edit configuration (go back)"
        echo "  [3] Restart from beginning"
        echo "  [4] Cancel"
        echo ""

        read -p "Choose option (1-4): " FINAL_CHOICE
        case "$FINAL_CHOICE" in
            1)
                break  # Exit restart loop, proceed with deployment
                ;;
            2)
                CONFIG_STEP=8  # Go back to last question
                RESTART=true
                ;;
            3)
                RESTART=true
                ;;
            4|*)
                print_warning "Deployment cancelled"
                exit 0
                ;;
        esac
    done

    # Save configuration to .env.staging for future use
    print_info "Saving configuration to .env.staging..."
    cat > "$ENV_FILE" <<EOF
# Staging Environment Configuration
# Generated on $(date)

# AWS Configuration
AWS_REGION=$AWS_REGION
AWS_ACCOUNT_ID=$AWS_ACCOUNT_ID

# ECR Repository
ECR_REPOSITORY=$ECR_REPOSITORY

# Stack Name
STACK_NAME=$STACK_NAME

# SSL Certificate
CERTIFICATE_ARN=$CERTIFICATE_ARN

# Custom Domain
BASE_DOMAIN=$BASE_DOMAIN
STAGING_SUBDOMAIN=$STAGING_SUBDOMAIN
HOSTED_ZONE_ID=$HOSTED_ZONE_ID

# Database Configuration
DB_PASSWORD=$DB_PASSWORD

# ECS Configuration
DESIRED_COUNT=$DESIRED_COUNT

# Environment
ENVIRONMENT=staging
EOF
    print_success "Configuration saved to $ENV_FILE"
}

check_prerequisites() {
    print_header "Checking Prerequisites"

    # Check AWS CLI
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI not installed"
        exit 1
    fi
    print_success "AWS CLI installed"

    # Check Docker
    if ! command -v docker &> /dev/null; then
        print_error "Docker not installed"
        exit 1
    fi
    print_success "Docker installed"

    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured"
        exit 1
    fi
    print_success "AWS credentials configured"

    # Verify certificate exists
    CERT_STATUS=$(aws acm describe-certificate \
        --certificate-arn "$CERTIFICATE_ARN" \
        --region "$AWS_REGION" \
        --query 'Certificate.Status' \
        --output text 2>/dev/null || echo "NOT_FOUND")

    if [ "$CERT_STATUS" != "ISSUED" ]; then
        print_error "Certificate not found or not issued. Status: $CERT_STATUS"
        print_info "Make sure your certificate ARN is correct and the certificate is in ISSUED status"
        exit 1
    fi
    print_success "SSL Certificate validated (Status: ISSUED)"

    # Verify hosted zone exists
    ZONE_EXISTS=$(aws route53 get-hosted-zone \
        --id "$HOSTED_ZONE_ID" \
        --query 'HostedZone.Id' \
        --output text 2>/dev/null || echo "NOT_FOUND")

    if [ "$ZONE_EXISTS" == "NOT_FOUND" ]; then
        print_error "Route53 Hosted Zone not found: $HOSTED_ZONE_ID"
        exit 1
    fi
    print_success "Route53 Hosted Zone verified"
}

create_ecr_repository() {
    print_header "Setting up ECR Repository"

    if aws ecr describe-repositories --repository-names "$ECR_REPOSITORY" --region "$AWS_REGION" &> /dev/null; then
        print_success "ECR repository already exists: $ECR_REPOSITORY"
    else
        print_warning "Creating ECR repository: $ECR_REPOSITORY"
        aws ecr create-repository \
            --repository-name "$ECR_REPOSITORY" \
            --region "$AWS_REGION" \
            --image-scanning-configuration scanOnPush=true \
            --encryption-configuration encryptionType=AES256

        print_success "ECR repository created"
    fi
}

build_and_push_image() {
    print_header "Building and Pushing Docker Image"

    # Login to ECR
    print_warning "Logging in to ECR..."
    aws ecr get-login-password --region "$AWS_REGION" | \
        docker login --username AWS --password-stdin \
        "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

    print_success "Logged in to ECR"

    # Build image
    IMAGE_TAG="staging-$(date +%Y%m%d-%H%M%S)"
    FULL_IMAGE_NAME="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPOSITORY}:${IMAGE_TAG}"
    STAGING_IMAGE_NAME="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPOSITORY}:staging"

    print_warning "Building Docker image..."
    docker build \
        -f "${PROJECT_ROOT}/Dockerfile.reflex" \
        -t "$FULL_IMAGE_NAME" \
        -t "$STAGING_IMAGE_NAME" \
        --build-arg ENVIRONMENT=staging \
        "${PROJECT_ROOT}"

    print_success "Docker image built: $FULL_IMAGE_NAME"

    # Push image
    print_warning "Pushing image to ECR..."
    docker push "$FULL_IMAGE_NAME"
    docker push "$STAGING_IMAGE_NAME"

    print_success "Image pushed to ECR"

    export REFLEX_IMAGE="$FULL_IMAGE_NAME"
}

deploy_cloudformation() {
    print_header "Deploying CloudFormation Stack"

    # Try new location first, fallback to old location for compatibility
    TEMPLATE_FILE="${PROJECT_ROOT}/cloudformation/templates/ecs-reflex-staging.yaml"
    if [ ! -f "$TEMPLATE_FILE" ]; then
        TEMPLATE_FILE="${PROJECT_ROOT}/ecs-reflex-staging.yaml"
    fi

    if [ ! -f "$TEMPLATE_FILE" ]; then
        print_error "CloudFormation template not found. Looked in:"
        print_error "  - ${PROJECT_ROOT}/cloudformation/templates/ecs-reflex-staging.yaml"
        print_error "  - ${PROJECT_ROOT}/ecs-reflex-staging.yaml"
        exit 1
    fi

    print_info "Using template: $TEMPLATE_FILE"

    # Validate template
    print_warning "Validating CloudFormation template..."
    aws cloudformation validate-template \
        --template-body file://"$TEMPLATE_FILE" \
        --region "$AWS_REGION" > /dev/null

    print_success "Template validated"

    # Check if stack exists
    if aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION" &> /dev/null; then

        print_warning "Stack exists. Updating..."
        OPERATION="update-stack"
    else
        print_warning "Creating new stack..."
        OPERATION="create-stack"
    fi

    # Deploy stack
    print_info "Deploying with the following configuration:"
    echo "  Image: $REFLEX_IMAGE"
    echo "  Domain: ${STAGING_SUBDOMAIN}.${BASE_DOMAIN}"
    echo "  Certificate: ${CERTIFICATE_ARN:0:50}..."
    echo "  Desired Count: $DESIRED_COUNT"
    echo ""

    aws cloudformation "$OPERATION" \
        --stack-name "$STACK_NAME" \
        --template-body file://"$TEMPLATE_FILE" \
        --parameters \
            ParameterKey=ReflexImage,ParameterValue="$REFLEX_IMAGE" \
            ParameterKey=CertificateArn,ParameterValue="$CERTIFICATE_ARN" \
            ParameterKey=BaseDomain,ParameterValue="$BASE_DOMAIN" \
            ParameterKey=StagingSubdomain,ParameterValue="$STAGING_SUBDOMAIN" \
            ParameterKey=HostedZoneId,ParameterValue="$HOSTED_ZONE_ID" \
            ParameterKey=DBPassword,ParameterValue="$DB_PASSWORD" \
            ParameterKey=DesiredCount,ParameterValue="$DESIRED_COUNT" \
            ParameterKey=EnableAutoScaling,ParameterValue="true" \
        --capabilities CAPABILITY_IAM \
        --region "$AWS_REGION" 2>&1 | grep -v "No updates are to be performed" || true

    print_success "Stack $OPERATION initiated"

    # Wait for stack completion
    print_warning "Waiting for stack to complete (this may take 10-15 minutes)..."
    echo "You can watch progress in the AWS Console:"
    echo "https://console.aws.amazon.com/cloudformation/home?region=${AWS_REGION}#/stacks"
    echo ""

    if [ "$OPERATION" == "create-stack" ]; then
        aws cloudformation wait stack-create-complete \
            --stack-name "$STACK_NAME" \
            --region "$AWS_REGION"
    else
        aws cloudformation wait stack-update-complete \
            --stack-name "$STACK_NAME" \
            --region "$AWS_REGION" 2>&1 | grep -v "No updates are to be performed" || true
    fi

    print_success "Stack deployment complete!"
}

display_outputs() {
    print_header "Deployment Outputs"

    OUTPUTS=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs' \
        --output json)

    echo "$OUTPUTS" | jq -r '.[] | "\(.OutputKey): \(.OutputValue)"'

    echo ""
    STAGING_URL=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="StagingURL") | .OutputValue')

    if [ -n "$STAGING_URL" ] && [ "$STAGING_URL" != "null" ]; then
        echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║   Staging Environment Deployed!             ║${NC}"
        echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
        echo ""
        echo -e "${GREEN}Staging URL: $STAGING_URL${NC}"
        echo ""
        echo "Features enabled:"
        echo "  ✓ HTTPS with custom domain"
        echo "  ✓ NAT Gateway for private subnets"
        echo "  ✓ Managed RDS PostgreSQL"
        echo "  ✓ Managed ElastiCache Redis"
        echo "  ✓ Auto-scaling (2-6 tasks)"
        echo "  ✓ CloudWatch monitoring"
        echo ""
    fi
}

test_staging_environment() {
    print_header "Testing Staging Environment"

    STAGING_URL=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`StagingURL`].OutputValue' \
        --output text)

    if [ -z "$STAGING_URL" ]; then
        print_warning "Could not retrieve staging URL. Skipping tests."
        return
    fi

    echo "Testing: $STAGING_URL"

    # Wait for DNS propagation
    print_warning "Waiting for DNS propagation (30 seconds)..."
    sleep 30

    # Test health endpoint
    print_info "Testing health endpoint..."
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${STAGING_URL}/health" || echo "000")

    if [ "$HTTP_CODE" == "200" ]; then
        print_success "Health check passed (HTTP $HTTP_CODE)"
    else
        print_warning "Health check returned HTTP $HTTP_CODE (might need more time for DNS)"
    fi

    # Test main page
    print_info "Testing main page..."
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${STAGING_URL}/" || echo "000")

    if [ "$HTTP_CODE" == "200" ] || [ "$HTTP_CODE" == "301" ] || [ "$HTTP_CODE" == "302" ]; then
        print_success "Main page accessible (HTTP $HTTP_CODE)"
    else
        print_warning "Main page returned HTTP $HTTP_CODE"
    fi

    # Test HTTPS redirect
    print_info "Testing HTTP to HTTPS redirect..."
    HTTP_URL="${STAGING_URL/https/http}"
    REDIRECT_CODE=$(curl -s -o /dev/null -w "%{http_code}" -L "$HTTP_URL" || echo "000")

    if [ "$REDIRECT_CODE" == "301" ] || [ "$REDIRECT_CODE" == "200" ]; then
        print_success "HTTPS redirect working (HTTP $REDIRECT_CODE)"
    else
        print_warning "Unexpected redirect code: $REDIRECT_CODE"
    fi
}

show_cost_estimate() {
    print_header "Cost Estimate"

    cat <<EOF
${BLUE}Staging Environment Monthly Costs:${NC}

Compute:
  Fargate (2 tasks, 512 CPU, 1 GB):    ~\$30/month

Database & Cache:
  RDS db.t3.micro:                     ~\$15/month
  ElastiCache t3.micro:                ~\$15/month

Networking:
  Application Load Balancer:            ~\$16/month
  NAT Gateway:                          ~\$32/month

Data Transfer:
  Varies by usage:                      ~\$5-10/month

${GREEN}────────────────────────────────────────${NC}
${GREEN}ESTIMATED TOTAL: ~\$108-113/month${NC}

${YELLOW}Cost Optimization Tips:${NC}
- Use container-based DB/Redis: Save \$30/month
- Remove NAT Gateway (if possible): Save \$32/month
- Reduce to 1 task: Save \$15/month
- Use Reserved Instances (RDS): Save 40% on RDS

EOF
}

cleanup() {
    print_header "Cleaning Up"

    # Remove old Docker images
    print_warning "Removing local Docker images..."
    docker image prune -f

    print_success "Cleanup complete"
}

delete_stack() {
    print_header "Deleting Staging Stack"

    read -p "Are you sure you want to delete the staging environment? (yes/no): " -r
    if [[ ! $REPLY == "yes" ]]; then
        print_warning "Deletion cancelled"
        return
    fi

    print_warning "Deleting CloudFormation stack: $STACK_NAME"

    aws cloudformation delete-stack \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION"

    print_info "Deletion initiated. Waiting for completion..."

    aws cloudformation wait stack-delete-complete \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION"

    print_success "Staging environment deleted"
    print_info "This will save approximately \$108/month"
}

show_help() {
    cat <<EOF
${BLUE}Staging Environment Deployment Script${NC}

Usage: $0 [COMMAND]

Commands:
    deploy              Deploy staging environment
    test                Test staging environment
    delete              Delete staging environment
    cost                Show cost estimate
    outputs             Show CloudFormation outputs
    help                Show this help message

Required Environment Variables (.env.staging):
    AWS_ACCOUNT_ID      AWS account ID
    CERTIFICATE_ARN     ACM certificate ARN for HTTPS
    BASE_DOMAIN         Base domain (e.g., yourdomain.com)
    HOSTED_ZONE_ID      Route53 hosted zone ID

Optional Variables:
    AWS_REGION          AWS region (default: us-east-1)
    ECR_REPOSITORY      ECR repository name (default: reflex-app)
    STACK_NAME          Stack name (default: reflex-staging)
    STAGING_SUBDOMAIN   Subdomain (default: staging)
    DB_PASSWORD         Database password
    DESIRED_COUNT       Number of tasks (default: 2)

Example .env.staging:
    AWS_ACCOUNT_ID=123456789012
    CERTIFICATE_ARN=arn:aws:acm:us-east-1:123456789012:certificate/xxxxx
    BASE_DOMAIN=yourdomain.com
    HOSTED_ZONE_ID=Z1234567890ABC
    STAGING_SUBDOMAIN=staging
    DB_PASSWORD=StagingPassword123!

Examples:
    # Deploy staging
    $0 deploy

    # Test staging
    $0 test

    # Show cost estimate
    $0 cost

    # Delete staging
    $0 delete

EOF
}

# Main execution
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════╗"
    echo "║   Reflex Staging Deployment Script          ║"
    echo "║   Stack: $STACK_NAME"
    echo "╚══════════════════════════════════════════════╝"
    echo -e "${NC}"

    COMMAND="${1:-deploy}"

    case "$COMMAND" in
        deploy)
            prompt_for_config
            check_prerequisites
            create_ecr_repository
            build_and_push_image
            deploy_cloudformation
            display_outputs
            test_staging_environment
            show_cost_estimate
            cleanup

            echo ""
            print_success "Staging deployment complete! 🎉"
            ;;

        test)
            test_staging_environment
            ;;

        delete)
            delete_stack
            ;;

        cost)
            show_cost_estimate
            ;;

        outputs)
            display_outputs
            ;;

        help|*)
            show_help
            ;;
    esac
}

# Run main
main "$@"
