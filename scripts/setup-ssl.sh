#!/bin/bash

#################################################
# SSL Certificate Setup Script for AWS ACM
#################################################

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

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

# Get domain from user
print_header "AWS ACM SSL Certificate Setup"

read -p "Enter your base domain (e.g., yourdomain.com): " BASE_DOMAIN
read -p "AWS Region [us-east-1]: " AWS_REGION
AWS_REGION=${AWS_REGION:-us-east-1}

echo ""
echo -e "${BLUE}Configuration:${NC}"
echo "  Domain: $BASE_DOMAIN"
echo "  Wildcard: *.$BASE_DOMAIN"
echo "  Region: $AWS_REGION"
echo ""

read -p "Proceed? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 1
fi

print_header "Requesting SSL Certificate"

# Request wildcard certificate
CERT_ARN=$(aws acm request-certificate \
    --domain-name "$BASE_DOMAIN" \
    --subject-alternative-names "*.$BASE_DOMAIN" \
    --validation-method DNS \
    --region "$AWS_REGION" \
    --query 'CertificateArn' \
    --output text)

print_success "Certificate requested: $CERT_ARN"

# Wait for certificate details
sleep 5

print_header "DNS Validation Records"

echo -e "${YELLOW}To validate your certificate, add these DNS records to your domain:${NC}\n"

# Get validation records
aws acm describe-certificate \
    --certificate-arn "$CERT_ARN" \
    --region "$AWS_REGION" \
    --query 'Certificate.DomainValidationOptions[*].[DomainName,ResourceRecord.Name,ResourceRecord.Type,ResourceRecord.Value]' \
    --output table

echo ""
print_warning "Add these CNAME records to your DNS provider"
echo ""
echo "If using Route53, run:"
echo -e "${BLUE}./setup-route53.sh${NC}"
echo ""

# Optionally wait for validation
read -p "Wait for validation to complete? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_warning "Waiting for certificate validation (this may take several minutes)..."

    aws acm wait certificate-validated \
        --certificate-arn "$CERT_ARN" \
        --region "$AWS_REGION"

    print_success "Certificate validated!"
fi

print_header "Certificate Details"

echo "Certificate ARN: $CERT_ARN"
echo ""
echo "Add this to your .env file:"
echo "CERTIFICATE_ARN=$CERT_ARN"
echo ""

print_success "SSL certificate setup complete!"
