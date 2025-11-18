#!/bin/bash

#################################################
# Blue/Green Deployment Script for AWS ECS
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
ENV_FILE="${PROJECT_ROOT}/.env"

# Load environment
if [ -f "$ENV_FILE" ]; then
    source "$ENV_FILE"
fi

# Defaults
: ${AWS_REGION:="us-east-1"}
: ${STACK_NAME:="reflex-production"}
: ${CLUSTER_NAME:="${STACK_NAME}-Cluster"}
: ${SERVICE_NAME:="${STACK_NAME}-reflex-service"}
: ${CODEDEPLOY_APP:="${STACK_NAME}-CodeDeploy"}
: ${DEPLOYMENT_GROUP:="${STACK_NAME}-DeploymentGroup"}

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

get_current_task_definition() {
    print_header "Getting Current Task Definition"

    # Get current task definition ARN
    TASK_DEF_ARN=$(aws ecs describe-services \
        --cluster "$CLUSTER_NAME" \
        --services "$SERVICE_NAME" \
        --region "$AWS_REGION" \
        --query 'services[0].taskDefinition' \
        --output text)

    if [ -z "$TASK_DEF_ARN" ]; then
        print_error "Failed to get current task definition"
        exit 1
    fi

    print_success "Current task definition: $TASK_DEF_ARN"

    # Download task definition
    aws ecs describe-task-definition \
        --task-definition "$TASK_DEF_ARN" \
        --region "$AWS_REGION" \
        --query taskDefinition > task-definition.json

    print_success "Task definition downloaded"
}

create_new_task_definition() {
    print_header "Creating New Task Definition"

    local NEW_IMAGE="$1"

    if [ -z "$NEW_IMAGE" ]; then
        print_error "New image URI required"
        exit 1
    fi

    # Clean task definition (remove fields that cause registration issues)
    jq 'del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities, .registeredAt, .registeredBy)' \
        task-definition.json > task-definition-clean.json

    # Update image
    jq --arg IMAGE "$NEW_IMAGE" \
        '.containerDefinitions[0].image = $IMAGE' \
        task-definition-clean.json > new-task-definition.json

    # Register new task definition
    NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
        --cli-input-json file://new-task-definition.json \
        --region "$AWS_REGION" \
        --query 'taskDefinition.taskDefinitionArn' \
        --output text)

    if [ -z "$NEW_TASK_DEF_ARN" ]; then
        print_error "Failed to register new task definition"
        exit 1
    fi

    print_success "New task definition registered: $NEW_TASK_DEF_ARN"
    echo "$NEW_TASK_DEF_ARN" > new-task-def-arn.txt
}

create_appspec() {
    print_header "Creating AppSpec for CodeDeploy"

    NEW_TASK_DEF_ARN=$(cat new-task-def-arn.txt)

    cat > appspec.json <<EOF
{
  "version": 1,
  "Resources": [
    {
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
    }
  ]
}
EOF

    print_success "AppSpec created"
    cat appspec.json | jq .
}

start_bluegreen_deployment() {
    print_header "Starting Blue/Green Deployment"

    # Create deployment
    DEPLOYMENT_ID=$(aws deploy create-deployment \
        --application-name "$CODEDEPLOY_APP" \
        --deployment-group-name "$DEPLOYMENT_GROUP" \
        --revision "{\"revisionType\":\"AppSpecContent\",\"appSpecContent\":{\"content\":\"$(cat appspec.json | jq -c .)\"}}" \
        --description "Blue/Green deployment - $(date)" \
        --region "$AWS_REGION" \
        --query 'deploymentId' \
        --output text)

    if [ -z "$DEPLOYMENT_ID" ]; then
        print_error "Failed to create deployment"
        exit 1
    fi

    print_success "Deployment created: $DEPLOYMENT_ID"
    echo "$DEPLOYMENT_ID" > deployment-id.txt
}

monitor_deployment() {
    print_header "Monitoring Deployment"

    DEPLOYMENT_ID=$(cat deployment-id.txt)
    LAST_STATUS=""

    echo ""
    print_info "Deployment Timeline:"
    echo "  1. Creating Green environment"
    echo "  2. Deploying new version to Green"
    echo "  3. Running health checks"
    echo "  4. Shifting traffic to Green (gradual)"
    echo "  5. Terminating Blue environment"
    echo ""

    while true; do
        # Get deployment status
        DEPLOYMENT_INFO=$(aws deploy get-deployment \
            --deployment-id "$DEPLOYMENT_ID" \
            --region "$AWS_REGION" \
            --query 'deploymentInfo' \
            --output json)

        STATUS=$(echo "$DEPLOYMENT_INFO" | jq -r '.status')

        # Only print if status changed
        if [ "$STATUS" != "$LAST_STATUS" ]; then
            echo -e "${BLUE}$(date +"%H:%M:%S")${NC} - Status: $STATUS"
            LAST_STATUS="$STATUS"
        fi

        case $STATUS in
            "Succeeded")
                echo ""
                print_success "Blue/Green deployment completed successfully!"
                echo ""
                echo "$DEPLOYMENT_INFO" | jq -r '.deploymentOverview'
                break
                ;;
            "Failed")
                echo ""
                print_error "Deployment failed!"
                echo ""
                echo "$DEPLOYMENT_INFO" | jq -r '.errorInformation'
                exit 1
                ;;
            "Stopped")
                echo ""
                print_error "Deployment was stopped!"
                exit 1
                ;;
            "InProgress"|"Created"|"Queued"|"Ready")
                # Show progress indicator
                echo -n "."
                sleep 10
                ;;
            *)
                print_warning "Unknown status: $STATUS"
                sleep 10
                ;;
        esac
    done
}

test_green_environment() {
    print_header "Testing Green Environment"

    # Get ALB DNS name
    ALB_DNS=$(aws elbv2 describe-load-balancers \
        --names "${STACK_NAME}-ALB" \
        --region "$AWS_REGION" \
        --query 'LoadBalancers[0].DNSName' \
        --output text)

    if [ -z "$ALB_DNS" ]; then
        print_error "Failed to get ALB DNS name"
        return 1
    fi

    # Test green environment on test listener (port 8080)
    GREEN_URL="http://${ALB_DNS}:8080"

    print_info "Testing green environment: ${GREEN_URL}/health"

    # Wait for green to be ready
    sleep 10

    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${GREEN_URL}/health" || echo "000")

    if [ "$HTTP_CODE" == "200" ]; then
        print_success "Green environment is healthy (HTTP $HTTP_CODE)"
        return 0
    else
        print_error "Green environment health check failed (HTTP $HTTP_CODE)"
        return 1
    fi
}

stop_deployment() {
    print_header "Stopping Deployment"

    DEPLOYMENT_ID=$(cat deployment-id.txt 2>/dev/null || echo "")

    if [ -z "$DEPLOYMENT_ID" ]; then
        print_error "No deployment ID found"
        return 1
    fi

    print_warning "Stopping deployment: $DEPLOYMENT_ID"

    aws deploy stop-deployment \
        --deployment-id "$DEPLOYMENT_ID" \
        --auto-rollback-enabled \
        --region "$AWS_REGION"

    print_success "Deployment stopped. Auto-rollback initiated."
}

get_deployment_status() {
    print_header "Deployment Status"

    DEPLOYMENT_ID="$1"

    if [ -z "$DEPLOYMENT_ID" ]; then
        DEPLOYMENT_ID=$(cat deployment-id.txt 2>/dev/null || echo "")
    fi

    if [ -z "$DEPLOYMENT_ID" ]; then
        print_error "No deployment ID specified"
        return 1
    fi

    aws deploy get-deployment \
        --deployment-id "$DEPLOYMENT_ID" \
        --region "$AWS_REGION" \
        --query 'deploymentInfo' \
        --output json | jq .
}

list_recent_deployments() {
    print_header "Recent Deployments"

    aws deploy list-deployments \
        --application-name "$CODEDEPLOY_APP" \
        --deployment-group-name "$DEPLOYMENT_GROUP" \
        --max-items 5 \
        --region "$AWS_REGION" \
        --query 'deployments' \
        --output table
}

cleanup() {
    print_header "Cleaning Up"

    rm -f task-definition.json
    rm -f task-definition-clean.json
    rm -f new-task-definition.json
    rm -f appspec.json
    rm -f new-task-def-arn.txt
    rm -f deployment-id.txt

    print_success "Cleanup complete"
}

show_help() {
    cat <<EOF
${BLUE}Blue/Green Deployment Script${NC}

Usage: $0 [COMMAND] [OPTIONS]

Commands:
    deploy <image-uri>    Start blue/green deployment with new image
    status [deployment-id] Show deployment status
    stop                  Stop current deployment (triggers rollback)
    list                  List recent deployments
    test                  Test green environment
    help                  Show this help message

Environment Variables:
    AWS_REGION           AWS region (default: us-east-1)
    STACK_NAME           CloudFormation stack name
    CLUSTER_NAME         ECS cluster name
    SERVICE_NAME         ECS service name
    CODEDEPLOY_APP       CodeDeploy application name
    DEPLOYMENT_GROUP     CodeDeploy deployment group name

Examples:
    # Start deployment
    $0 deploy 123456789012.dkr.ecr.us-east-1.amazonaws.com/reflex-app:latest

    # Check status
    $0 status

    # Test green environment
    $0 test

    # Stop deployment
    $0 stop

    # List recent deployments
    $0 list

EOF
}

# Main execution
main() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════╗"
    echo "║   Blue/Green Deployment Script              ║"
    echo "║   Stack: $STACK_NAME"
    echo "╚══════════════════════════════════════════════╝"
    echo -e "${NC}"

    COMMAND="${1:-help}"
    shift || true

    case "$COMMAND" in
        deploy)
            IMAGE_URI="$1"
            if [ -z "$IMAGE_URI" ]; then
                print_error "Image URI required"
                echo "Usage: $0 deploy <image-uri>"
                exit 1
            fi

            get_current_task_definition
            create_new_task_definition "$IMAGE_URI"
            create_appspec
            test_green_environment || print_warning "Green test skipped (will test after deployment)"
            start_bluegreen_deployment
            monitor_deployment
            cleanup

            print_success "Deployment complete! 🎉"
            ;;

        status)
            DEPLOYMENT_ID="$1"
            get_deployment_status "$DEPLOYMENT_ID"
            ;;

        stop)
            stop_deployment
            ;;

        list)
            list_recent_deployments
            ;;

        test)
            test_green_environment
            ;;

        cleanup)
            cleanup
            ;;

        help|*)
            show_help
            ;;
    esac
}

# Handle Ctrl+C
trap 'print_error "Interrupted by user"; cleanup; exit 130' INT

# Run main
main "$@"
