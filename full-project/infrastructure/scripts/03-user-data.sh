#!/usr/bin/env bash
# EC2 launch-template user-data script.
# This runs on first boot of each instance in the Auto Scaling Group.
# Goal: pull all service images from ECR and start them via a docker compose file
# baked into the AMI (or pulled from S3).
#
# Typically you'd bake everything into a custom AMI using Packer.
# We use user-data for the demo so students can see what's happening.

set -euxo pipefail
exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1

REGION="$(curl -s http://169.254.169.254/latest/meta-data/placement/region)"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
REGISTRY="$ACCOUNT.dkr.ecr.$REGION.amazonaws.com"
TAG="${IMAGE_TAG:-prod-latest}"

# Install Docker (Amazon Linux 2023)
dnf install -y docker amazon-cloudwatch-agent
systemctl enable --now docker

# Install docker compose plugin
mkdir -p /usr/local/lib/docker/cli-plugins
curl -sL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Login to ECR
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"

# Pull compose file from S3 (uploaded by the deploy pipeline)
mkdir -p /opt/ecommerce
aws s3 cp "s3://ecommerce-${ENVIRONMENT:-staging}-config/docker-compose.aws.yml" /opt/ecommerce/docker-compose.yml
aws s3 cp "s3://ecommerce-${ENVIRONMENT:-staging}-config/.env" /opt/ecommerce/.env

# Pull images & start
cd /opt/ecommerce
REGISTRY="$REGISTRY" TAG="$TAG" docker compose pull
REGISTRY="$REGISTRY" TAG="$TAG" docker compose up -d

# CloudWatch agent — ships container logs to log groups
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<EOF
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          { "file_path": "/var/log/user-data.log", "log_group_name": "/ecommerce/${ENVIRONMENT:-staging}/user-data", "log_stream_name": "{instance_id}" }
        ]
      }
    }
  },
  "metrics": {
    "metrics_collected": {
      "mem":  { "measurement": ["mem_used_percent"] },
      "disk": { "measurement": ["used_percent"], "resources": ["/"] }
    },
    "append_dimensions": { "InstanceId": "${!aws:InstanceId}", "AutoScalingGroupName": "${!aws:AutoScalingGroupName}" }
  }
}
EOF
systemctl enable --now amazon-cloudwatch-agent

echo "User-data complete."
