#!/bin/bash

# Build and Push Script for {{PROJECT_DESCRIPTION}}
# This script builds Docker images and pushes them to ECR
# Run this script locally after running 01-aws-setup.sh

set -e

# Color codes for terminal output
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'

# Check if AWS configuration exists
[ -f .env.aws ] || { echo -e "${RED}.env.aws missing – run 01-aws-setup.sh${NC}"; exit 1; }

# Load AWS configuration
source .env.aws

# Target platforms for multi-architecture builds
PLATFORM=linux/amd64,linux/arm64

echo -e "${GREEN}🔨 Build & push SERVER and RUNNER images (${PLATFORM})${NC}"

# Login to ECR registry
aws ecr get-login-password --region "$AWS_REGION" | \
docker login --username AWS --password-stdin "$(echo "$SERVER_URI" | cut -d'/' -f1)"

# Create multi-platform builder (or use existing one)
docker buildx create --use --name multi >/dev/null 2>&1 || docker buildx use multi

# Build and push server image with multi-platform support
docker buildx build --platform $PLATFORM \
  -t "$SERVER_URI:latest" -f docker/Dockerfile.server --push .

# Build and push runner image with multi-platform support
docker buildx build --platform $PLATFORM \
  -t "$RUNNER_URI:{{RUNNER_VERSION}}"   -f docker/Dockerfile.runner --push .

# Display success message with pushed image URIs
echo -e "${GREEN}✅ Images pushed:${NC}"
echo "• $SERVER_URI:latest"
echo "• $RUNNER_URI:{{RUNNER_VERSION}}"