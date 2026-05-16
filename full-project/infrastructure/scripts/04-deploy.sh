#!/usr/bin/env bash
# End-to-end deploy: build → push → upload compose config to S3 → ASG instance refresh.
# Assumes infrastructure (VPC, RDS, ALB, ASG) is already created via the AWS console.

set -euo pipefail
: "${ENVIRONMENT:?Set ENVIRONMENT=staging or prod}"
REGION="${AWS_REGION:-us-east-1}"
TAG="${IMAGE_TAG:-$(git rev-parse --short HEAD)}"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
REGISTRY="$ACCOUNT.dkr.ecr.$REGION.amazonaws.com"
ASG_NAME="ecommerce-${ENVIRONMENT}-asg"
CONFIG_BUCKET="ecommerce-${ENVIRONMENT}-config"

echo "▶ Build & push (tag=$TAG)"
IMAGE_TAG="$TAG" bash "$(dirname "$0")/02-build-and-push.sh"

echo "▶ Upload compose config"
aws s3 cp "$(dirname "$0")/docker-compose.aws.yml" "s3://$CONFIG_BUCKET/docker-compose.aws.yml"

echo "▶ Triggering ASG instance refresh"
aws autoscaling start-instance-refresh \
  --auto-scaling-group-name "$ASG_NAME" \
  --preferences '{"MinHealthyPercentage":50,"InstanceWarmup":120}' \
  --region "$REGION"

echo "✓ Deploy started. Watch in the ASG console — Activity → Instance refresh."
