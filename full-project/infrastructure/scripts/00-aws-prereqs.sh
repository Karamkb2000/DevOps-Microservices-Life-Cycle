#!/usr/bin/env bash
# Sanity-check the local environment before students run any AWS scripts.
# Run: bash 00-aws-prereqs.sh

set -euo pipefail

need() { command -v "$1" >/dev/null || { echo "Missing: $1"; exit 1; } }

echo "Checking required tools..."
need aws
need docker
need jq

echo "Checking AWS credentials..."
aws sts get-caller-identity --output table

echo "Default region:"
aws configure get region || echo "(none set — set with: aws configure set region us-east-1)"

echo
echo "All prerequisites satisfied."
