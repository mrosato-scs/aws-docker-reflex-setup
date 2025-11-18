#################################################
# Staging Environment Deployment Script (PowerShell)
# With Interactive Navigation Menu
#################################################

$ErrorActionPreference = "Stop"

# Configuration
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir
$EnvFile = Join-Path $ProjectRoot ".env.staging"

# Colors
function Write-Header {
    param([string]$Message)
    Write-Host "`n========================================" -ForegroundColor Blue
    Write-Host $Message -ForegroundColor Blue
    Write-Host "========================================`n" -ForegroundColor Blue
}

function Write-Success {
    param([string]$Message)
    Write-Host "✓ $Message" -ForegroundColor Green
}

function Write-ErrorMsg {
    param([string]$Message)
    Write-Host "✗ $Message" -ForegroundColor Red
}

function Write-WarningMsg {
    param([string]$Message)
    Write-Host "⚠ $Message" -ForegroundColor Yellow
}

function Write-Info {
    param([string]$Message)
    Write-Host "ℹ $Message" -ForegroundColor Cyan
}

# Interactive prompt with navigation menu
function Read-HostWithMenu {
    param(
        [string]$Prompt,
        [string]$CurrentValue,
        [string]$HelpText
    )

    while ($true) {
        Write-Host ""
        if ($HelpText) {
            Write-Info $HelpText
        }

        Write-Host $Prompt -ForegroundColor Blue
        if ($CurrentValue) {
            Write-Host "Current value: $CurrentValue"
        }

        Write-Host ""
        Write-Host "  [1] Enter new value"
        if ($CurrentValue) {
            Write-Host "  [2] Keep current value"
        }
        Write-Host "  [b] Go back to previous question"
        Write-Host "  [r] Restart configuration from beginning"
        Write-Host "  [c] Cancel deployment"
        Write-Host ""

        $option = Read-Host "Choose option"

        switch ($option.ToLower()) {
            "1" {
                $newValue = Read-Host "Enter value"
                if ($newValue) {
                    return @{ Value = $newValue; Action = "Continue" }
                } else {
                    Write-WarningMsg "Value cannot be empty. Try again."
                }
            }
            "2" {
                if ($CurrentValue) {
                    return @{ Value = $CurrentValue; Action = "Continue" }
                } else {
                    Write-WarningMsg "No current value to keep."
                }
            }
            "b" {
                return @{ Value = $null; Action = "Back" }
            }
            "r" {
                return @{ Value = $null; Action = "Restart" }
            }
            "c" {
                Write-WarningMsg "Deployment cancelled by user"
                exit 0
            }
            default {
                Write-WarningMsg "Invalid option. Please choose 1, 2, b, r, or c."
            }
        }
    }
}

# Interactive configuration with navigation
function Get-Configuration {
    $restart = $true

    while ($restart) {
        $restart = $false
        $configStep = 0

        Write-Header "Configuration Setup"

        # Initialize config
        $config = @{
            AWS_REGION = "us-east-1"
            ECR_REPOSITORY = "reflex-app"
            STACK_NAME = "reflex-staging"
            STAGING_SUBDOMAIN = "staging"
            DB_PASSWORD = "StagingPassword123!"
            DESIRED_COUNT = "2"
        }

        # Load existing configuration if available
        if (Test-Path $EnvFile) {
            Write-Info "Found existing .env.staging file. Loading defaults..."
            Get-Content $EnvFile | ForEach-Object {
                if ($_ -match '^([^#][^=]+)=(.+)$') {
                    $config[$matches[1].Trim()] = $matches[2].Trim()
                }
            }
        }

        # Auto-detect AWS Account ID
        try {
            $detectedAccount = (aws sts get-caller-identity --query Account --output text 2>$null)
            if ($detectedAccount) {
                $config.AWS_ACCOUNT_ID = $detectedAccount
                Write-Success "Auto-detected AWS Account ID: $detectedAccount"
            }
        } catch {}

        # Step 0: AWS Region
        while ($configStep -eq 0) {
            $result = Read-HostWithMenu "AWS Region" $config.AWS_REGION ""
            switch ($result.Action) {
                "Continue" { $config.AWS_REGION = $result.Value; $configStep = 1 }
                "Back" { Write-WarningMsg "Already at first question" }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 1: AWS Account ID
        while ($configStep -eq 1) {
            $result = Read-HostWithMenu "AWS Account ID" $config.AWS_ACCOUNT_ID ""
            switch ($result.Action) {
                "Continue" { $config.AWS_ACCOUNT_ID = $result.Value; $configStep = 2 }
                "Back" { $configStep = 0 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 2: ECR Repository
        while ($configStep -eq 2) {
            $result = Read-HostWithMenu "ECR Repository name" $config.ECR_REPOSITORY ""
            switch ($result.Action) {
                "Continue" { $config.ECR_REPOSITORY = $result.Value; $configStep = 3 }
                "Back" { $configStep = 1 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 3: Stack Name
        while ($configStep -eq 3) {
            $result = Read-HostWithMenu "Stack Name" $config.STACK_NAME ""
            switch ($result.Action) {
                "Continue" { $config.STACK_NAME = $result.Value; $configStep = 4 }
                "Back" { $configStep = 2 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 4: Certificate ARN
        while ($configStep -eq 4) {
            $result = Read-HostWithMenu "Certificate ARN" $config.CERTIFICATE_ARN "Example: arn:aws:acm:us-east-1:123456789012:certificate/xxxxx"
            switch ($result.Action) {
                "Continue" { $config.CERTIFICATE_ARN = $result.Value; $configStep = 5 }
                "Back" { $configStep = 3 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 5: Base Domain
        while ($configStep -eq 5) {
            $result = Read-HostWithMenu "Base Domain (e.g., yourdomain.com)" $config.BASE_DOMAIN ""
            switch ($result.Action) {
                "Continue" { $config.BASE_DOMAIN = $result.Value; $configStep = 6 }
                "Back" { $configStep = 4 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 6: Staging Subdomain
        while ($configStep -eq 6) {
            $result = Read-HostWithMenu "Staging Subdomain" $config.STAGING_SUBDOMAIN "Full URL will be: subdomain.domain"
            switch ($result.Action) {
                "Continue" { $config.STAGING_SUBDOMAIN = $result.Value; $configStep = 7 }
                "Back" { $configStep = 5 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 7: Hosted Zone ID
        while ($configStep -eq 7) {
            $result = Read-HostWithMenu "Hosted Zone ID" $config.HOSTED_ZONE_ID "Example: Z1234567890ABC"
            switch ($result.Action) {
                "Continue" { $config.HOSTED_ZONE_ID = $result.Value; $configStep = 8 }
                "Back" { $configStep = 6 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 8: Database Password
        while ($configStep -eq 8) {
            $result = Read-HostWithMenu "Database Password" $config.DB_PASSWORD ""
            switch ($result.Action) {
                "Continue" { $config.DB_PASSWORD = $result.Value; $configStep = 9 }
                "Back" { $configStep = 7 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Step 9: Desired Count
        while ($configStep -eq 9) {
            $result = Read-HostWithMenu "Number of tasks (1-6)" $config.DESIRED_COUNT ""
            switch ($result.Action) {
                "Continue" { $config.DESIRED_COUNT = $result.Value; $configStep = 10 }
                "Back" { $configStep = 8 }
                "Restart" { $restart = $true; break }
            }
            if ($restart) { break }
        }
        if ($restart) { continue }

        # Validation
        if ([string]::IsNullOrEmpty($config.AWS_ACCOUNT_ID) -or
            [string]::IsNullOrEmpty($config.CERTIFICATE_ARN) -or
            [string]::IsNullOrEmpty($config.BASE_DOMAIN) -or
            [string]::IsNullOrEmpty($config.HOSTED_ZONE_ID)) {
            Write-ErrorMsg "Missing required configuration values!"
            Write-Host "Required: AWS_ACCOUNT_ID, CERTIFICATE_ARN, BASE_DOMAIN, HOSTED_ZONE_ID"
            Write-Host ""
            Read-Host "Press Enter to restart configuration"
            $restart = $true
            continue
        }

        # Display configuration summary
        Write-Host ""
        Write-Header "Configuration Summary"
        Write-Host "AWS Region:          $($config.AWS_REGION)"
        Write-Host "AWS Account ID:      $($config.AWS_ACCOUNT_ID)"
        Write-Host "ECR Repository:      $($config.ECR_REPOSITORY)"
        Write-Host "Stack Name:          $($config.STACK_NAME)"
        Write-Host "Certificate ARN:     $($config.CERTIFICATE_ARN.Substring(0, [Math]::Min(50, $config.CERTIFICATE_ARN.Length)))..."
        Write-Host "Domain:              $($config.STAGING_SUBDOMAIN).$($config.BASE_DOMAIN)"
        Write-Host "Hosted Zone ID:      $($config.HOSTED_ZONE_ID)"
        Write-Host "Database Password:   $($config.DB_PASSWORD.Substring(0, [Math]::Min(5, $config.DB_PASSWORD.Length)))***"
        Write-Host "Desired Task Count:  $($config.DESIRED_COUNT)"
        Write-Host ""
        Write-Host "  [1] Proceed with deployment"
        Write-Host "  [2] Edit configuration (go back)"
        Write-Host "  [3] Restart from beginning"
        Write-Host "  [4] Cancel"
        Write-Host ""

        $finalChoice = Read-Host "Choose option (1-4)"
        switch ($finalChoice) {
            "1" { break }  # Exit restart loop
            "2" { $configStep = 8; $restart = $true }  # Go back
            "3" { $restart = $true }  # Restart
            default {
                Write-WarningMsg "Deployment cancelled"
                exit 0
            }
        }
    }

    # Save configuration
    Write-Info "Saving configuration to .env.staging..."
    $envContent = @"
# Staging Environment Configuration
# Generated on $(Get-Date)

# AWS Configuration
AWS_REGION=$($config.AWS_REGION)
AWS_ACCOUNT_ID=$($config.AWS_ACCOUNT_ID)

# ECR Repository
ECR_REPOSITORY=$($config.ECR_REPOSITORY)

# Stack Name
STACK_NAME=$($config.STACK_NAME)

# SSL Certificate
CERTIFICATE_ARN=$($config.CERTIFICATE_ARN)

# Custom Domain
BASE_DOMAIN=$($config.BASE_DOMAIN)
STAGING_SUBDOMAIN=$($config.STAGING_SUBDOMAIN)
HOSTED_ZONE_ID=$($config.HOSTED_ZONE_ID)

# Database Configuration
DB_PASSWORD=$($config.DB_PASSWORD)

# ECS Configuration
DESIRED_COUNT=$($config.DESIRED_COUNT)

# Environment
ENVIRONMENT=staging
"@
    Set-Content -Path $EnvFile -Value $envContent
    Write-Success "Configuration saved to $EnvFile"

    return $config
}

function Test-Prerequisites {
    param($config)

    Write-Header "Checking Prerequisites"

    # Check AWS CLI
    try {
        $null = aws --version
        Write-Success "AWS CLI installed"
    } catch {
        Write-ErrorMsg "AWS CLI not installed"
        exit 1
    }

    # Check Docker
    try {
        $null = docker --version
        Write-Success "Docker installed"
    } catch {
        Write-ErrorMsg "Docker not installed"
        exit 1
    }

    # Check AWS credentials
    try {
        $null = aws sts get-caller-identity
        Write-Success "AWS credentials configured"
    } catch {
        Write-ErrorMsg "AWS credentials not configured"
        exit 1
    }

    # Verify certificate
    try {
        $certStatus = aws acm describe-certificate `
            --certificate-arn $config.CERTIFICATE_ARN `
            --region $config.AWS_REGION `
            --query 'Certificate.Status' `
            --output text 2>$null

        if ($certStatus -ne "ISSUED") {
            Write-ErrorMsg "Certificate not found or not issued. Status: $certStatus"
            exit 1
        }
        Write-Success "SSL Certificate validated (Status: ISSUED)"
    } catch {
        Write-ErrorMsg "Failed to validate certificate"
        exit 1
    }

    # Verify hosted zone
    try {
        $null = aws route53 get-hosted-zone `
            --id $config.HOSTED_ZONE_ID `
            --query 'HostedZone.Id' `
            --output text 2>$null
        Write-Success "Route53 Hosted Zone verified"
    } catch {
        Write-ErrorMsg "Route53 Hosted Zone not found: $($config.HOSTED_ZONE_ID)"
        exit 1
    }
}

function New-ECRRepository {
    param($config)

    Write-Header "Setting up ECR Repository"

    $repoExists = $false
    try {
        $null = aws ecr describe-repositories `
            --repository-names $config.ECR_REPOSITORY `
            --region $config.AWS_REGION 2>$null
        $repoExists = $true
    } catch {}

    if ($repoExists) {
        Write-Success "ECR repository already exists: $($config.ECR_REPOSITORY)"
    } else {
        Write-WarningMsg "Creating ECR repository: $($config.ECR_REPOSITORY)"
        aws ecr create-repository `
            --repository-name $config.ECR_REPOSITORY `
            --region $config.AWS_REGION `
            --image-scanning-configuration scanOnPush=true `
            --encryption-configuration encryptionType=AES256

        Write-Success "ECR repository created"
    }
}

function Build-AndPushImage {
    param($config)

    Write-Header "Building and Pushing Docker Image"

    # Login to ECR
    Write-WarningMsg "Logging in to ECR..."
    $loginCmd = aws ecr get-login-password --region $config.AWS_REGION
    $loginCmd | docker login --username AWS --password-stdin "$($config.AWS_ACCOUNT_ID).dkr.ecr.$($config.AWS_REGION).amazonaws.com"
    Write-Success "Logged in to ECR"

    # Build image
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $imageTag = "staging-$timestamp"
    $fullImageName = "$($config.AWS_ACCOUNT_ID).dkr.ecr.$($config.AWS_REGION).amazonaws.com/$($config.ECR_REPOSITORY):$imageTag"
    $stagingImageName = "$($config.AWS_ACCOUNT_ID).dkr.ecr.$($config.AWS_REGION).amazonaws.com/$($config.ECR_REPOSITORY):staging"

    Write-WarningMsg "Building Docker image..."
    $dockerfilePath = Join-Path $ProjectRoot "Dockerfile.reflex"
    docker build `
        -f $dockerfilePath `
        -t $fullImageName `
        -t $stagingImageName `
        --build-arg ENVIRONMENT=staging `
        $ProjectRoot

    Write-Success "Docker image built: $fullImageName"

    # Push image
    Write-WarningMsg "Pushing image to ECR..."
    docker push $fullImageName
    docker push $stagingImageName
    Write-Success "Image pushed to ECR"

    return $fullImageName
}

function Deploy-CloudFormation {
    param($config, $imageUri)

    Write-Header "Deploying CloudFormation Stack"

    $templateFile = Join-Path $ProjectRoot "ecs-reflex-staging.yaml"

    if (-not (Test-Path $templateFile)) {
        Write-ErrorMsg "CloudFormation template not found: $templateFile"
        exit 1
    }

    # Validate template
    Write-WarningMsg "Validating CloudFormation template..."
    $null = aws cloudformation validate-template `
        --template-body "file://$templateFile" `
        --region $config.AWS_REGION
    Write-Success "Template validated"

    # Check if stack exists
    $stackExists = $false
    try {
        $null = aws cloudformation describe-stacks `
            --stack-name $config.STACK_NAME `
            --region $config.AWS_REGION 2>$null
        $stackExists = $true
    } catch {}

    $operation = if ($stackExists) { "update-stack" } else { "create-stack" }
    Write-WarningMsg "$(if ($stackExists) { 'Updating' } else { 'Creating' }) stack..."

    # Deploy
    Write-Info "Deploying with the following configuration:"
    Write-Host "  Image: $imageUri"
    Write-Host "  Domain: $($config.STAGING_SUBDOMAIN).$($config.BASE_DOMAIN)"
    Write-Host "  Desired Count: $($config.DESIRED_COUNT)"
    Write-Host ""

    aws cloudformation $operation `
        --stack-name $config.STACK_NAME `
        --template-body "file://$templateFile" `
        --parameters `
            "ParameterKey=ReflexImage,ParameterValue=$imageUri" `
            "ParameterKey=CertificateArn,ParameterValue=$($config.CERTIFICATE_ARN)" `
            "ParameterKey=BaseDomain,ParameterValue=$($config.BASE_DOMAIN)" `
            "ParameterKey=StagingSubdomain,ParameterValue=$($config.STAGING_SUBDOMAIN)" `
            "ParameterKey=HostedZoneId,ParameterValue=$($config.HOSTED_ZONE_ID)" `
            "ParameterKey=DBPassword,ParameterValue=$($config.DB_PASSWORD)" `
            "ParameterKey=DesiredCount,ParameterValue=$($config.DESIRED_COUNT)" `
            "ParameterKey=EnableAutoScaling,ParameterValue=true" `
        --capabilities CAPABILITY_IAM `
        --region $config.AWS_REGION

    Write-Success "Stack $operation initiated"

    # Wait for completion
    Write-WarningMsg "Waiting for stack to complete (this may take 10-15 minutes)..."
    Write-Host "You can watch progress in the AWS Console:"
    Write-Host "https://console.aws.amazon.com/cloudformation/home?region=$($config.AWS_REGION)#/stacks"
    Write-Host ""

    $waitCommand = if ($stackExists) { "stack-update-complete" } else { "stack-create-complete" }
    aws cloudformation wait $waitCommand `
        --stack-name $config.STACK_NAME `
        --region $config.AWS_REGION

    Write-Success "Stack deployment complete!"
}

function Show-Outputs {
    param($config)

    Write-Header "Deployment Outputs"

    $outputs = aws cloudformation describe-stacks `
        --stack-name $config.STACK_NAME `
        --region $config.AWS_REGION `
        --query 'Stacks[0].Outputs' `
        --output json | ConvertFrom-Json

    foreach ($output in $outputs) {
        Write-Host "$($output.OutputKey): $($output.OutputValue)"
    }

    Write-Host ""
    $stagingUrl = ($outputs | Where-Object { $_.OutputKey -eq "StagingURL" }).OutputValue

    if ($stagingUrl) {
        Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Green
        Write-Host "║   Staging Environment Deployed!             ║" -ForegroundColor Green
        Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Green
        Write-Host ""
        Write-Host "Staging URL: $stagingUrl" -ForegroundColor Green
        Write-Host ""
        Write-Host "Features enabled:"
        Write-Host "  ✓ HTTPS with custom domain"
        Write-Host "  ✓ NAT Gateway for private subnets"
        Write-Host "  ✓ Managed RDS PostgreSQL"
        Write-Host "  ✓ Managed ElastiCache Redis"
        Write-Host "  ✓ Auto-scaling (2-6 tasks)"
        Write-Host "  ✓ CloudWatch monitoring"
        Write-Host ""
    }
}

# Main execution
Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Blue
Write-Host "║   Reflex Staging Deployment Script          ║" -ForegroundColor Blue
Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Blue
Write-Host ""

$config = Get-Configuration
Test-Prerequisites $config
New-ECRRepository $config
$imageUri = Build-AndPushImage $config
Deploy-CloudFormation $config $imageUri
Show-Outputs $config

# Cleanup
Write-Header "Cleaning Up"
docker image prune -f
Write-Success "Cleanup complete"

Write-Host ""
Write-Success "Staging deployment complete! 🎉"
