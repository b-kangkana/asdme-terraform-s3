#!/bin/bash
# deploy-ui.sh - One-command build & deploy for UI apps
# Usage:
#   ./deploy-ui.sh all        # Deploy both admin and frontend
#   ./deploy-ui.sh admin      # Deploy admin only
#   ./deploy-ui.sh frontend   # Deploy frontend only
#
# Prerequisites:
#   - Node.js and npm installed locally
#   - AWS CLI configured with 'asdme' profile
#   - Run from terraform-s3-ui/ directory

set -e

# --- Configuration ---
S3_BUCKET="asd-infinitra"
AWS_PROFILE="asdme"
AWS_REGION="us-west-2"
BRANCH="feature/static-export"

# Paths relative to this script's location
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ADMIN_DIR="$SCRIPT_DIR/../ASD.me---Telehealth-Admin-"
FRONTEND_DIR="$SCRIPT_DIR/../ASD.me---AI-Native-Telehealth-Platform---Frontend"

# CloudFront distribution IDs (update after first terraform apply)
ADMIN_CF_ID="${ADMIN_CF_ID:-REPLACE_AFTER_TERRAFORM_APPLY}"
FRONTEND_CF_ID="${FRONTEND_CF_ID:-REPLACE_AFTER_TERRAFORM_APPLY}"

# CloudFront domains (update after first terraform apply)
ADMIN_CF_DOMAIN="${ADMIN_CF_DOMAIN:-REPLACE_AFTER_TERRAFORM_APPLY}"
FRONTEND_CF_DOMAIN="${FRONTEND_CF_DOMAIN:-REPLACE_AFTER_TERRAFORM_APPLY}"

# --- Functions ---

check_prerequisites() {
  command -v node >/dev/null 2>&1 || { echo "ERROR: node not found"; exit 1; }
  command -v npm >/dev/null 2>&1 || { echo "ERROR: npm not found"; exit 1; }
  command -v aws >/dev/null 2>&1 || { echo "ERROR: aws cli not found"; exit 1; }
}

deploy_admin() {
  echo ""
  echo "============================================"
  echo "  Deploying Admin UI"
  echo "============================================"
  
  cd "$ADMIN_DIR"
  
  echo "[1/5] Switching to $BRANCH branch..."
  git checkout "$BRANCH"
  git pull origin "$BRANCH" 2>/dev/null || true
  
  echo "[2/5] Installing dependencies..."
  npm ci --silent
  
  echo "[3/5] Building static export..."
  NEXT_PUBLIC_BASE_API_URL="https://$ADMIN_CF_DOMAIN" \
  NEXT_PUBLIC_FILE_BASE_URL="https://$S3_BUCKET.s3.$AWS_REGION.amazonaws.com" \
  NEXT_PUBLIC_FRONTEND_URL="https://$FRONTEND_CF_DOMAIN" \
  npm run build
  
  echo "[4/5] Uploading to S3..."
  aws s3 sync out/ "s3://$S3_BUCKET/admin/" \
    --delete \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION"
  
  echo "[5/5] Invalidating CloudFront cache..."
  aws cloudfront create-invalidation \
    --distribution-id "$ADMIN_CF_ID" \
    --paths "/*" \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --output text --query 'Invalidation.Id'
  
  echo "✓ Admin deployed: https://$ADMIN_CF_DOMAIN"
  cd "$SCRIPT_DIR"
}

deploy_frontend() {
  echo ""
  echo "============================================"
  echo "  Deploying Frontend UI"
  echo "============================================"
  
  cd "$FRONTEND_DIR"
  
  echo "[1/5] Switching to $BRANCH branch..."
  git checkout "$BRANCH"
  git pull origin "$BRANCH" 2>/dev/null || true
  
  echo "[2/5] Installing dependencies..."
  npm ci --silent
  
  echo "[3/5] Building static export..."
  NEXT_PUBLIC_BASE_API_URL="https://$FRONTEND_CF_DOMAIN" \
  VONAGE_APPLICATION_ID="e9879c40-888f-415e-beca-ce3501807053" \
  npm run build
  
  echo "[4/5] Uploading to S3..."
  aws s3 sync out/ "s3://$S3_BUCKET/frontend/" \
    --delete \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION"
  
  echo "[5/5] Invalidating CloudFront cache..."
  aws cloudfront create-invalidation \
    --distribution-id "$FRONTEND_CF_ID" \
    --paths "/*" \
    --profile "$AWS_PROFILE" \
    --region "$AWS_REGION" \
    --output text --query 'Invalidation.Id'
  
  echo "✓ Frontend deployed: https://$FRONTEND_CF_DOMAIN"
  cd "$SCRIPT_DIR"
}

# --- Main ---

check_prerequisites

case "${1:-all}" in
  admin)    deploy_admin ;;
  frontend) deploy_frontend ;;
  all)      deploy_admin; deploy_frontend ;;
  *)
    echo "Usage: $0 [admin|frontend|all]"
    echo ""
    echo "Environment variables (optional overrides):"
    echo "  ADMIN_CF_ID       - Admin CloudFront distribution ID"
    echo "  FRONTEND_CF_ID    - Frontend CloudFront distribution ID"
    echo "  ADMIN_CF_DOMAIN   - Admin CloudFront domain"
    echo "  FRONTEND_CF_DOMAIN - Frontend CloudFront domain"
    exit 1
    ;;
esac

echo ""
echo "============================================"
echo "  Deployment complete!"
echo "============================================"
