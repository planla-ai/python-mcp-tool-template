#!/bin/bash

# Secure Docker Build Script for {{PROJECT_DESCRIPTION}}
# This script builds Docker images with build secrets for private packages
# 
# Use Cases:
# - Corporate GitLab private repositories
# - Company internal Python packages
# - Private PyPI repositories
# - API key protected packages
#
# Perfect for enterprise environments and corporate development

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🔐 Building Docker images with build secrets...${NC}"
echo -e "${YELLOW}💼 Corporate/Enterprise build mode${NC}"

# Check for various credential files
SECRETS_FOUND=false

# Check if pip.conf exists (for private PyPI repos)
if [ -f "pip.conf" ]; then
    echo -e "${YELLOW}📦 Found pip.conf - using as build secret${NC}"
    PIP_SECRET="--secret id=pip-conf,src=pip.conf"
    SECRETS_FOUND=true
else
    echo -e "${YELLOW}ℹ️  No pip.conf found${NC}"
    PIP_SECRET=""
fi

# Check if .pypirc exists (for private package publishing)
if [ -f ".pypirc" ]; then
    echo -e "${YELLOW}📦 Found .pypirc - using as build secret${NC}"
    PYPIRC_SECRET="--secret id=pypirc,src=.pypirc"
    SECRETS_FOUND=true
else
    echo -e "${YELLOW}ℹ️  No .pypirc found${NC}"
    PYPIRC_SECRET=""
fi

# Check if .netrc exists (for GitLab/GitHub authentication)
if [ -f ".netrc" ]; then
    echo -e "${YELLOW}📦 Found .netrc - using as build secret${NC}"
    NETRC_SECRET="--secret id=netrc,src=.netrc"
    SECRETS_FOUND=true
else
    echo -e "${YELLOW}ℹ️  No .netrc found${NC}"
    NETRC_SECRET=""
fi

# Check if requirements-private.txt exists
if [ -f "requirements-private.txt" ]; then
    echo -e "${YELLOW}📦 Found requirements-private.txt - using as build secret${NC}"
    PRIVATE_REQS_SECRET="--secret id=private-reqs,src=requirements-private.txt"
    SECRETS_FOUND=true
else
    echo -e "${YELLOW}ℹ️  No requirements-private.txt found${NC}"
    PRIVATE_REQS_SECRET=""
fi

if [ "$SECRETS_FOUND" = true ]; then
    echo -e "${GREEN}🔒 Building with enterprise security mode${NC}"
else
    echo -e "${YELLOW}⚠️  No credential files found - building in standard mode${NC}"
    echo -e "${YELLOW}💡 For corporate use, add: pip.conf, .pypirc, .netrc, or requirements-private.txt${NC}"
fi

# Build server image with secrets
echo -e "${YELLOW}🔨 Building server image...${NC}"
docker build \
    $PIP_SECRET \
    $PYPIRC_SECRET \
    $NETRC_SECRET \
    $PRIVATE_REQS_SECRET \
    -f docker/Dockerfile.server \
    -t {{SERVER_CONTAINER_NAME}}:secure \
    .

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Server image built successfully!${NC}"
else
    echo -e "${RED}❌ Server image build failed${NC}"
    exit 1
fi

# Build runner image with secrets
echo -e "${YELLOW}🔨 Building runner image...${NC}"
docker build \
    $PIP_SECRET \
    $PYPIRC_SECRET \
    $NETRC_SECRET \
    $PRIVATE_REQS_SECRET \
    -f docker/Dockerfile.runner \
    -t {{RUNNER_CONTAINER_NAME}}:secure \
    .

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Runner image built successfully!${NC}"
else
    echo -e "${RED}❌ Runner image build failed${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}🎉 Secure build completed!${NC}"
echo ""
echo -e "${YELLOW}📋 Built images:${NC}"
echo "• {{SERVER_CONTAINER_NAME}}:secure"
echo "• {{RUNNER_CONTAINER_NAME}}:secure"
echo ""
echo -e "${YELLOW}🚀 To run locally:${NC}"
echo "docker run -p {{APP_PORT}}:{{APP_PORT}} {{SERVER_CONTAINER_NAME}}:secure"
echo ""
echo -e "${YELLOW}💡 To use in docker-compose:${NC}"
echo "Update docker-compose.yml to use '{{SERVER_CONTAINER_NAME}}:secure'"
echo ""
echo -e "${YELLOW}🔐 Security Benefits:${NC}"
echo "• Private package credentials not embedded in image layers"
echo "• Build secrets automatically cleaned after build"
echo "• Image history doesn't contain sensitive information"
echo "• Perfect for corporate GitLab environments"
echo ""
echo -e "${YELLOW}🏢 Corporate Usage Examples:${NC}"
echo "• pip.conf       → Private PyPI repositories"
echo "• .pypirc        → Package publishing credentials"
echo "• .netrc         → GitLab/GitHub authentication"
echo "• requirements-private.txt → Separate private packages" 