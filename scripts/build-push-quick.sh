#!/bin/bash

# Quick Build & Push Script for {{PROJECT_DESCRIPTION}}
# This script builds and pushes both server and runner images to ECR
# Optimized for daily development workflow

set -e

# Color codes for terminal output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🚀 Quick Build & Push {{PROJECT_DESCRIPTION}} to ECR${NC}"

# Check if AWS configuration file exists
if [ ! -f .env.aws ]; then
    echo -e "${RED}❌ .env.aws file not found. Run 01-aws-setup.sh first${NC}"
    exit 1
fi

# Load AWS environment variables
echo -e "${YELLOW}📦 Loading AWS configuration...${NC}"
source .env.aws

# Validate required environment variables
if [ -z "$SERVER_URI" ] || [ -z "$RUNNER_URI" ] || [ -z "$AWS_REGION" ]; then
    echo -e "${RED}❌ Required environment variables not found in .env.aws${NC}"
    echo "Expected: SERVER_URI, RUNNER_URI, AWS_REGION"
    exit 1
fi

# Login to ECR registry
echo -e "${YELLOW}🔐 Logging into ECR...${NC}"
aws ecr get-login-password --region "$AWS_REGION" | \
docker login --username AWS --password-stdin "$(echo "$SERVER_URI" | cut -d'/' -f1)"

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ ECR login failed${NC}"
    exit 1
fi

# Check if buildx multi-arch builder exists, create if needed
if ! docker buildx inspect multi-arch >/dev/null 2>&1; then
    echo -e "${YELLOW}🔧 Creating buildx builder...${NC}"
    docker buildx create --name multi-arch --use >/dev/null 2>&1 || true
else
    docker buildx use multi-arch
fi

# Build and push server image with multi-platform support
echo -e "${YELLOW}🔨 Building and pushing SERVER image...${NC}"
echo -e "${YELLOW}   Platform: linux/amd64,linux/arm64${NC}"
echo -e "${YELLOW}   Target: $SERVER_URI:latest${NC}"

docker buildx build \
    --platform linux/amd64,linux/arm64 \
    -t "$SERVER_URI:latest" \
    -f docker/Dockerfile.server \
    --push \
    .

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Server image build failed${NC}"
    exit 1
fi

# Build and push runner image with multi-platform support
echo -e "${YELLOW}🔨 Building and pushing RUNNER image...${NC}"
echo -e "${YELLOW}   Platform: linux/amd64,linux/arm64${NC}"
echo -e "${YELLOW}   Target: $RUNNER_URI:{{RUNNER_VERSION}}${NC}"

docker buildx build \
    --platform linux/amd64,linux/arm64 \
    -t "$RUNNER_URI:{{RUNNER_VERSION}}" \
    -f docker/Dockerfile.runner \
    --push \
    .

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Runner image build failed${NC}"
    exit 1
fi

# Display success message and next steps
echo -e "${GREEN}✅ Build and push completed successfully!${NC}"
echo ""
echo -e "${YELLOW}📦 Images pushed:${NC}"
echo "• Server: $SERVER_URI:latest"
echo "• Runner: $RUNNER_URI:{{RUNNER_VERSION}}"
echo ""
echo -e "${YELLOW}🚀 Ready to deploy on EC2:${NC}"
echo "   cd ~/deployment && ./04-deploy.sh"
echo ""
echo -e "${YELLOW}🔄 Or update existing deployment:${NC}"
echo "   cd ~/deployment && ./05-update.sh"
echo ""
echo -e "${YELLOW}💡 Don't forget to update your EC2 .env file with:${NC}"
echo "   SERVER_URI=$SERVER_URI"
echo "   RUNNER_URI=$RUNNER_URI" 