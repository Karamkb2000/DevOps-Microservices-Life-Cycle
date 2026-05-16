#!/usr/bin/env bash
# Build all images locally and push to ECR.
# Useful for the first manual deploy before CI/CD is wired up.
# Run from repo root: bash infrastructure/scripts/02-build-and-push.sh

set -euo pipefail
REGION="${AWS_REGION:-us-east-1}"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
REGISTRY="$ACCOUNT.dkr.ecr.$REGION.amazonaws.com"
TAG="${IMAGE_TAG:-latest}"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"

build_push() {
  local name="$1" dir="$2"
  echo ">> Building $name from $dir"
  docker build -t "$REGISTRY/ecommerce-$name:$TAG" "$dir"
  docker push "$REGISTRY/ecommerce-$name:$TAG"
}

build_push auth-service        services/auth-service
build_push product-service     services/product-service
build_push order-service       services/order-service
build_push notification-service services/notification-service
build_push frontend            frontend
build_push nginx               nginx

echo "All images pushed to $REGISTRY (tag: $TAG)"
