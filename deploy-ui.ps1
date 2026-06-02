# deploy-ui.ps1 - One-command build & deploy for UI apps (Windows)
# Usage:
#   .\deploy-ui.ps1 all        # Deploy both admin and frontend
#   .\deploy-ui.ps1 admin      # Deploy admin only
#   .\deploy-ui.ps1 frontend   # Deploy frontend only

param(
    [ValidateSet("admin", "frontend", "all")]
    [string]$Target = "all"
)

$ErrorActionPreference = "Stop"

# --- Configuration ---
$S3_BUCKET = "asd-infinitra"
$AWS_PROFILE = "asdme"
$AWS_REGION = "us-west-2"
$BRANCH = "feature/static-export"

$SCRIPT_DIR = Split-Path -Parent $MyInvocation.MyCommand.Path
$ADMIN_DIR = Join-Path $SCRIPT_DIR "..\ASD.me---Telehealth-Admin-"
$FRONTEND_DIR = Join-Path $SCRIPT_DIR "..\ASD.me---AI-Native-Telehealth-Platform---Frontend"

# CloudFront distribution IDs (update after first terraform apply)
$ADMIN_CF_ID = if ($env:ADMIN_CF_ID) { $env:ADMIN_CF_ID } else { "ENCGNROYQZY2F" }
$FRONTEND_CF_ID = if ($env:FRONTEND_CF_ID) { $env:FRONTEND_CF_ID } else { "ECDR53RWZYHMZ" }
$ADMIN_CF_DOMAIN = if ($env:ADMIN_CF_DOMAIN) { $env:ADMIN_CF_DOMAIN } else { "d3n409iacd7489.cloudfront.net" }
$FRONTEND_CF_DOMAIN = if ($env:FRONTEND_CF_DOMAIN) { $env:FRONTEND_CF_DOMAIN } else { "d2h89qb4w45k31.cloudfront.net" }

# --- Functions ---

function Deploy-Admin {
    Write-Host "`n============================================" -ForegroundColor Cyan
    Write-Host "  Deploying Admin UI" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan

    Push-Location $ADMIN_DIR

    Write-Host "[1/5] Switching to $BRANCH branch..."
    git checkout $BRANCH
    try { git pull origin $BRANCH 2>&1 | Out-Null } catch {}

    Write-Host "[2/5] Installing dependencies..."
    npm ci --silent

    Write-Host "[3/5] Building static export..."
    $env:NEXT_PUBLIC_BASE_API_URL = "https://$ADMIN_CF_DOMAIN"
    $env:NEXT_PUBLIC_FILE_BASE_URL = "https://$S3_BUCKET.s3.$AWS_REGION.amazonaws.com"
    $env:NEXT_PUBLIC_FRONTEND_URL = "https://$FRONTEND_CF_DOMAIN"
    npm run build

    Write-Host "[4/5] Uploading to S3..."
    aws s3 sync out/ "s3://$S3_BUCKET/admin/" --delete --profile $AWS_PROFILE --region $AWS_REGION

    Write-Host "[5/5] Invalidating CloudFront cache..."
    aws cloudfront create-invalidation --distribution-id $ADMIN_CF_ID --paths "/*" --profile $AWS_PROFILE --region $AWS_REGION --output text --query "Invalidation.Id"

    Write-Host "Admin deployed: https://$ADMIN_CF_DOMAIN" -ForegroundColor Green
    Pop-Location
}

function Deploy-Frontend {
    Write-Host "`n============================================" -ForegroundColor Cyan
    Write-Host "  Deploying Frontend UI" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan

    Push-Location $FRONTEND_DIR

    Write-Host "[1/5] Switching to $BRANCH branch..."
    git checkout $BRANCH
    try { git pull origin $BRANCH 2>&1 | Out-Null } catch {}

    Write-Host "[2/5] Installing dependencies..."
    npm ci --silent

    Write-Host "[3/5] Building static export..."
    $env:NEXT_PUBLIC_BASE_API_URL = "https://$FRONTEND_CF_DOMAIN"
    $env:VONAGE_APPLICATION_ID = "e9879c40-888f-415e-beca-ce3501807053"
    npm run build

    Write-Host "[4/5] Uploading to S3..."
    aws s3 sync out/ "s3://$S3_BUCKET/frontend/" --delete --profile $AWS_PROFILE --region $AWS_REGION

    Write-Host "[5/5] Invalidating CloudFront cache..."
    aws cloudfront create-invalidation --distribution-id $FRONTEND_CF_ID --paths "/*" --profile $AWS_PROFILE --region $AWS_REGION --output text --query "Invalidation.Id"

    Write-Host "Frontend deployed: https://$FRONTEND_CF_DOMAIN" -ForegroundColor Green
    Pop-Location
}

# --- Main ---

switch ($Target) {
    "admin"    { Deploy-Admin }
    "frontend" { Deploy-Frontend }
    "all"      { Deploy-Admin; Deploy-Frontend }
}

Write-Host "`n============================================" -ForegroundColor Green
Write-Host "  Deployment complete!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
