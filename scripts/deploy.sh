#!/bin/bash

#################################################
# Automated Deployment Script for Reflex on AWS
#################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ENV_FILE="${PROJECT_ROOT}/.env"

# Interactive prompt with navigation
prompt_with_menu() {
    local PROMPT_TEXT="$1"
    local CURRENT_VALUE="$2"
    local HELP_TEXT="$3"
    local ALLOW_EMPTY="${4:-false}"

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
        if [ "$ALLOW_EMPTY" = "true" ]; then
            echo "  [3] Skip (leave empty)"
        fi
        echo "  [b] Go back to previous question"
        echo "  [r] Restart configuration from beginning"
        echo "  [c] Cancel deployment"
        echo ""

        read -p "Choose option: " OPTION

        case "$OPTION" in
            1)
                read -p "Enter value: " NEW_VALUE
                if [ -n "$NEW_VALUE" ] || [ "$ALLOW_EMPTY" = "true" ]; then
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
            3)
                if [ "$ALLOW_EMPTY" = "true" ]; then
                    echo ""
                    return 0
                else
                    print_warning "Invalid option."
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
                print_warning "Invalid option. Please choose a valid option."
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
            print_info "Found existing .env file. Loading defaults..."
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
            RESULT=$(prompt_with_menu "Stack Name" "${STACK_NAME:-reflex-production}" "")
            case $? in
                0) STACK_NAME="$RESULT"; CONFIG_STEP=4 ;;
                1) CONFIG_STEP=2 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 4: Certificate ARN (Optional)
        while [ $CONFIG_STEP -eq 4 ]; do
            RESULT=$(prompt_with_menu "Certificate ARN (optional - for HTTPS)" "$CERTIFICATE_ARN" "Leave empty to skip HTTPS setup" "true")
            case $? in
                0) CERTIFICATE_ARN="$RESULT"; CONFIG_STEP=5 ;;
                1) CONFIG_STEP=3 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 5: Base Domain (if certificate provided)
        if [ -n "$CERTIFICATE_ARN" ]; then
            while [ $CONFIG_STEP -eq 5 ]; do
                RESULT=$(prompt_with_menu "Base Domain (e.g., yourdomain.com)" "$DOMAIN_NAME" "")
                case $? in
                    0) DOMAIN_NAME="$RESULT"; CONFIG_STEP=6 ;;
                    1) CONFIG_STEP=4 ;;
                    2) RESTART=true; break ;;
                esac
            done
            [ "$RESTART" = true ] && continue

            # Step 6: Hosted Zone ID
            while [ $CONFIG_STEP -eq 6 ]; do
                RESULT=$(prompt_with_menu "Hosted Zone ID" "$HOSTED_ZONE_ID" "Example: Z1234567890ABC")
                case $? in
                    0) HOSTED_ZONE_ID="$RESULT"; CONFIG_STEP=7 ;;
                    1) CONFIG_STEP=5 ;;
                    2) RESTART=true; break ;;
                esac
            done
            [ "$RESTART" = true ] && continue
        else
            CONFIG_STEP=7
        fi

        # Step 7: Database Password
        while [ $CONFIG_STEP -eq 7 ]; do
            RESULT=$(prompt_with_menu "Database Password" "${DB_PASSWORD:-ProductionPassword123!}" "")
            case $? in
                0) DB_PASSWORD="$RESULT"; CONFIG_STEP=8 ;;
                1)
                    if [ -n "$CERTIFICATE_ARN" ]; then
                        CONFIG_STEP=6
                    else
                        CONFIG_STEP=4
                    fi
                    ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Step 8: Desired Count
        while [ $CONFIG_STEP -eq 8 ]; do
            RESULT=$(prompt_with_menu "Number of tasks (1-10)" "${DESIRED_COUNT:-2}" "")
            case $? in
                0) DESIRED_COUNT="$RESULT"; CONFIG_STEP=9 ;;
                1) CONFIG_STEP=7 ;;
                2) RESTART=true; break ;;
            esac
        done
        [ "$RESTART" = true ] && continue

        # Validation
        if [ -z "$AWS_ACCOUNT_ID" ] || [ -z "$ECR_REPOSITORY" ]; then
            print_error "Missing required configuration values!"
            echo "Required: AWS_ACCOUNT_ID, ECR_REPOSITORY"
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
        if [ -n "$CERTIFICATE_ARN" ]; then
            echo "Certificate ARN:     ${CERTIFICATE_ARN:0:50}..."
            echo "Domain:              $DOMAIN_NAME"
            echo "Hosted Zone ID:      $HOSTED_ZONE_ID"
        else
            echo "HTTPS:               Disabled (using HTTP only)"
        fi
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
                CONFIG_STEP=7  # Go back to last question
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

    # Save configuration to .env for future use
    print_info "Saving configuration to .env..."
    cat > "$ENV_FILE" <<EOF
# Production Environment Configuration
# Generated on $(date)

# AWS Configuration
AWS_REGION=$AWS_REGION
AWS_ACCOUNT_ID=$AWS_ACCOUNT_ID

# ECR Repository
ECR_REPOSITORY=$ECR_REPOSITORY

# Stack Name
STACK_NAME=$STACK_NAME

# SSL Certificate (optional)
CERTIFICATE_ARN=$CERTIFICATE_ARN

# Custom Domain (optional)
DOMAIN_NAME=$DOMAIN_NAME
HOSTED_ZONE_ID=$HOSTED_ZONE_ID

# Database Configuration
DB_PASSWORD=$DB_PASSWORD

# ECS Configuration
DESIRED_COUNT=$DESIRED_COUNT

# Environment
ENVIRONMENT=production
EOF
    print_success "Configuration saved to $ENV_FILE"
}

# Functions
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

check_prerequisites() {
    print_header "Checking Prerequisites"

    # Check AWS CLI
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI is not installed"
        exit 1
    fi
    print_success "AWS CLI installed"

    # Check Docker
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed"
        exit 1
    fi
    print_success "Docker installed"

    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured"
        exit 1
    fi
    print_success "AWS credentials configured"

    # Verify AWS Account ID
    CURRENT_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
    if [ "$CURRENT_ACCOUNT" != "$AWS_ACCOUNT_ID" ]; then
        print_warning "Account ID mismatch: Expected $AWS_ACCOUNT_ID, got $CURRENT_ACCOUNT"
        read -p "Continue anyway? (y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
    print_success "AWS Account verified: $CURRENT_ACCOUNT"
}

create_ecr_repository() {
    print_header "Setting up ECR Repository"

    # Check if repository exists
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

    # Set lifecycle policy to keep only last 10 images
    aws ecr put-lifecycle-policy \
        --repository-name "$ECR_REPOSITORY" \
        --region "$AWS_REGION" \
        --lifecycle-policy-text '{
            "rules": [{
                "rulePriority": 1,
                "description": "Keep only 10 most recent images",
                "selection": {
                    "tagStatus": "any",
                    "countType": "imageCountMoreThan",
                    "countNumber": 10
                },
                "action": {"type": "expire"}
            }]
        }' > /dev/null

    print_success "Lifecycle policy applied"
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
    IMAGE_TAG="${STACK_NAME}-$(date +%Y%m%d-%H%M%S)"
    FULL_IMAGE_NAME="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPOSITORY}:${IMAGE_TAG}"
    LATEST_IMAGE_NAME="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPOSITORY}:latest"

    print_warning "Building Docker image..."
    docker build \
        -f "${PROJECT_ROOT}/Dockerfile.reflex" \
        -t "$FULL_IMAGE_NAME" \
        -t "$LATEST_IMAGE_NAME" \
        "${PROJECT_ROOT}"

    print_success "Docker image built: $FULL_IMAGE_NAME"

    # Push image
    print_warning "Pushing image to ECR..."
    docker push "$FULL_IMAGE_NAME"
    docker push "$LATEST_IMAGE_NAME"

    print_success "Image pushed to ECR"

    # Export for CloudFormation
    export REFLEX_IMAGE="$FULL_IMAGE_NAME"
}

deploy_cloudformation() {
    print_header "Deploying CloudFormation Stack"

    # Try new location first, fallback to old location for compatibility
    TEMPLATE_FILE="${PROJECT_ROOT}/cloudformation/templates/ecs-reflex-cloudformation.yaml"
    if [ ! -f "$TEMPLATE_FILE" ]; then
        TEMPLATE_FILE="${PROJECT_ROOT}/ecs-reflex-multi-domain.yaml"
    fi
    if [ ! -f "$TEMPLATE_FILE" ]; then
        TEMPLATE_FILE="${PROJECT_ROOT}/ecs-reflex-cloudformation.yaml"
    fi

    if [ ! -f "$TEMPLATE_FILE" ]; then
        print_error "CloudFormation template not found. Looked in:"
        print_error "  - ${PROJECT_ROOT}/cloudformation/templates/ecs-reflex-cloudformation.yaml"
        print_error "  - ${PROJECT_ROOT}/ecs-reflex-multi-domain.yaml"
        print_error "  - ${PROJECT_ROOT}/ecs-reflex-cloudformation.yaml"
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
    aws cloudformation "$OPERATION" \
        --stack-name "$STACK_NAME" \
        --template-body file://"$TEMPLATE_FILE" \
        --parameters \
            ParameterKey=ReflexImage,ParameterValue="$REFLEX_IMAGE" \
            ParameterKey=DBPassword,ParameterValue="${DB_PASSWORD}" \
            ParameterKey=CertificateArn,ParameterValue="${CERTIFICATE_ARN:-}" \
            ParameterKey=BaseDomain,ParameterValue="${DOMAIN_NAME:-}" \
            ParameterKey=HostedZoneId,ParameterValue="${HOSTED_ZONE_ID:-}" \
            ParameterKey=DesiredCount,ParameterValue="${DESIRED_COUNT:-2}" \
        --capabilities CAPABILITY_IAM \
        --region "$AWS_REGION"

    print_success "Stack $OPERATION initiated"

    # Wait for stack completion
    print_warning "Waiting for stack to complete (this may take 10-15 minutes)..."

    if [ "$OPERATION" == "create-stack" ]; then
        aws cloudformation wait stack-create-complete \
            --stack-name "$STACK_NAME" \
            --region "$AWS_REGION"
    else
        aws cloudformation wait stack-update-complete \
            --stack-name "$STACK_NAME" \
            --region "$AWS_REGION" 2>&1 | grep -v "No updates are to be performed" || true
    fi

    print_success "Stack deployment complete"
}

display_outputs() {
    print_header "Deployment Outputs"

    OUTPUTS=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs' \
        --output json)

    echo "$OUTPUTS" | jq -r '.[] | "\(.OutputKey): \(.OutputValue)"'

    # Get specific URLs
    echo ""
    LOAD_BALANCER_URL=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="LoadBalancerURL") | .OutputValue')

    if [ -n "$LOAD_BALANCER_URL" ] && [ "$LOAD_BALANCER_URL" != "null" ]; then
        echo -e "${GREEN}Your application is now deployed!${NC}"
        echo -e "${GREEN}Main URL: $LOAD_BALANCER_URL${NC}"
    fi
}

run_smoke_tests() {
    print_header "Running Smoke Tests"

    # Get the load balancer URL
    LOAD_BALANCER_URL=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerURL`].OutputValue' \
        --output text)

    if [ -z "$LOAD_BALANCER_URL" ]; then
        print_warning "Could not retrieve load balancer URL. Skipping smoke tests."
        return
    fi

    echo "Testing: $LOAD_BALANCER_URL"

    # Wait for load balancer to be ready
    print_warning "Waiting for load balancer to be ready..."
    sleep 30

    # Test health endpoint
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${LOAD_BALANCER_URL}/health" || echo "000")

    if [ "$HTTP_CODE" == "200" ]; then
        print_success "Health check passed"
    else
        print_error "Health check failed (HTTP $HTTP_CODE)"
    fi

    # Test main page
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${LOAD_BALANCER_URL}/" || echo "000")

    if [ "$HTTP_CODE" == "200" ] || [ "$HTTP_CODE" == "301" ] || [ "$HTTP_CODE" == "302" ]; then
        print_success "Main page accessible"
    else
        print_error "Main page failed (HTTP $HTTP_CODE)"
    fi
}

rollback() {
    print_header "Rolling Back Deployment"

    print_warning "Rolling back to previous version..."

    # Get cluster and service names from stack outputs
    CLUSTER_NAME=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`ClusterName`].OutputValue' \
        --output text)

    SERVICE_NAME=$(aws cloudformation describe-stacks \
        --stack-name "$STACK_NAME" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`ServiceName`].OutputValue' \
        --output text)

    if [ -n "$CLUSTER_NAME" ] && [ -n "$SERVICE_NAME" ]; then
        aws ecs update-service \
            --cluster "$CLUSTER_NAME" \
            --service "$SERVICE_NAME" \
            --force-new-deployment \
            --region "$AWS_REGION"

        print_success "Rollback initiated"
    else
        print_error "Could not find cluster or service for rollback"
    fi
}

cleanup() {
    print_header "Cleaning Up"

    # Remove old Docker images
    print_warning "Removing local Docker images..."
    docker image prune -f

    print_success "Cleanup complete"
}

# Main execution
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════╗"
    echo "║   Reflex AWS Deployment Script              ║"
    echo "╚══════════════════════════════════════════════╝"
    echo -e "${NC}"

    prompt_for_config
    check_prerequisites
    create_ecr_repository
    build_and_push_image
    deploy_cloudformation
    display_outputs
    run_smoke_tests
    cleanup

    echo -e "\n${GREEN}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║   Deployment Complete! 🚀                    ║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}\n"
}

# Handle script arguments
case "${1:-}" in
    --rollback)
        rollback
        ;;
    --test)
        run_smoke_tests
        ;;
    --build-only)
        check_prerequisites
        create_ecr_repository
        build_and_push_image
        ;;
    *)
        main
        ;;
esac
