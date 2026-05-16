#!/usr/bin/env bash
# Creates one ECR repository per service. Idempotent — re-running is safe.
# Run after configuring AWS CLI: bash 01-create-ecr-repos.sh

set -euo pipefail
REGION="${AWS_REGION:-us-east-1}"
SERVICES=(auth-service product-service order-service notification-service frontend nginx)

for s in "${SERVICES[@]}"; do
  name="ecommerce-$s"
  if aws ecr describe-repositories --repository-names "$name" --region "$REGION" >/dev/null 2>&1; then
    echo "✓ $name exists"
  else
    aws ecr create-repository \
      --repository-name "$name" \
      --image-scanning-configuration scanOnPush=true \
      --image-tag-mutability MUTABLE \
      --region "$REGION" >/dev/null
    echo "+ $name created"
  fi
done

echo
echo "ECR registry: $(aws sts get-caller-identity --query Account --output text).dkr.ecr.$REGION.amazonaws.com"
