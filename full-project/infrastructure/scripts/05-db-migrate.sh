#!/usr/bin/env bash
# Run DB migrations against RDS from a bastion or your laptop with a SSH tunnel.
#
# Usage:
#   DB_HOST=... DB_USER=... DB_PASSWORD=... DB_NAME=ecommerce bash 05-db-migrate.sh

set -euo pipefail
: "${DB_HOST:?}"; : "${DB_USER:?}"; : "${DB_PASSWORD:?}"; : "${DB_NAME:?}"

for svc in auth-service product-service order-service notification-service; do
  echo ">> Migrating $svc"
  docker run --rm \
    -e DB_HOST="$DB_HOST" -e DB_PORT="${DB_PORT:-5432}" \
    -e DB_USER="$DB_USER" -e DB_PASSWORD="$DB_PASSWORD" -e DB_NAME="$DB_NAME" \
    "$(aws sts get-caller-identity --query Account --output text).dkr.ecr.${AWS_REGION:-us-east-1}.amazonaws.com/ecommerce-$svc:${IMAGE_TAG:-prod-latest}" \
    node src/db/migrate.js
done

echo "All migrations applied."
