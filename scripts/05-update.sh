#!/bin/bash

# Update Script for {{PROJECT_DESCRIPTION}}
# This script updates existing deployment with new Docker images
# Run this script on EC2 where docker-compose.yml and .env exist

set -e

# Color codes for terminal output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🔄 Starting {{PROJECT_DESCRIPTION}} Update...${NC}"

# Check if environment configuration file exists
if [ ! -f ".env" ]; then
    echo -e "${RED}❌ .env file not found. Make sure .env exists in current directory.${NC}"
    exit 1
fi

# Load environment variables
source .env

# Validate required environment variables for ECR access
if [ -z "$AWS_REGION" ] || [ -z "$SERVER_URI" ] || [ -z "$RUNNER_URI" ]; then
    echo -e "${RED}❌ Required environment variables not found in .env${NC}"
    echo "Expected: AWS_REGION, SERVER_URI, RUNNER_URI"
    exit 1
fi

# Display update configuration
echo -e "${YELLOW}📋 Update Configuration:${NC}"
echo "Server Image: $SERVER_URI:latest"
echo "Runner Image: $RUNNER_URI:{{RUNNER_VERSION}}"
echo "AWS Region: $AWS_REGION"

# Backup current container state for rollback purposes
echo -e "${YELLOW}💾 Backing up current state...${NC}"
docker-compose ps > backup-container-status.txt 2>/dev/null || true
docker-compose logs --tail=50 {{MAIN_CONTAINER_NAME}} > backup-logs.txt 2>/dev/null || true

# Extract ECR registry URL from SERVER_URI
ECR_REGISTRY=$(echo $SERVER_URI | cut -d'/' -f1)

# Login to ECR to access private repositories
echo -e "${YELLOW}🔐 Logging into ECR...${NC}"
aws ecr get-login-password --region $AWS_REGION | \
docker login --username AWS --password-stdin $ECR_REGISTRY

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ ECR login failed${NC}"
    exit 1
fi

# Check current image IDs for change detection
echo -e "${YELLOW}📥 Checking for image updates...${NC}"
OLD_SERVER_IMAGE_ID=$(docker images --format "{{.ID}}" $SERVER_URI:latest | head -1)
OLD_RUNNER_IMAGE_ID=$(docker images --format "{{.ID}}" $RUNNER_URI:{{RUNNER_VERSION}} | head -1)

# Pull latest images from ECR
docker pull $SERVER_URI:latest
docker pull $RUNNER_URI:{{RUNNER_VERSION}}

# Get new image IDs after pull
NEW_SERVER_IMAGE_ID=$(docker images --format "{{.ID}}" $SERVER_URI:latest | head -1)
NEW_RUNNER_IMAGE_ID=$(docker images --format "{{.ID}}" $RUNNER_URI:{{RUNNER_VERSION}} | head -1)

# Check if any images have actually changed
if [ "$OLD_SERVER_IMAGE_ID" = "$NEW_SERVER_IMAGE_ID" ] && [ "$OLD_RUNNER_IMAGE_ID" = "$NEW_RUNNER_IMAGE_ID" ]; then
    echo -e "${YELLOW}ℹ️  No image changes, update not required${NC}"
    echo -e "${GREEN}✅ System is up to date${NC}"
    exit 0
fi

# Display what images were updated
echo -e "${GREEN}✅ New images downloaded${NC}"
if [ "$OLD_SERVER_IMAGE_ID" != "$NEW_SERVER_IMAGE_ID" ]; then
    echo "Server - Old: $OLD_SERVER_IMAGE_ID, New: $NEW_SERVER_IMAGE_ID"
fi
if [ "$OLD_RUNNER_IMAGE_ID" != "$NEW_RUNNER_IMAGE_ID" ]; then
    echo "Runner - Old: $OLD_RUNNER_IMAGE_ID, New: $NEW_RUNNER_IMAGE_ID"
fi

# Perform rolling update
echo -e "${YELLOW}🔄 Starting rolling update...${NC}"

# Update containers with new images
echo -e "${YELLOW}📦 Updating containers...${NC}"
docker-compose up -d

# Wait for services to be ready
echo -e "${YELLOW}⏳ Waiting for services to start... (30 seconds)${NC}"
sleep 30

# Container status verification
echo -e "${YELLOW}🏥 Checking container status...${NC}"
MAX_RETRIES=5
RETRY_COUNT=0

# Retry loop to ensure containers are running properly
while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if docker-compose ps | grep -q "Up" && docker ps | grep -q "{{SERVER_CONTAINER_NAME}}"; then
        echo -e "${GREEN}✅ Container status check successful!${NC}"
        break
    else
        RETRY_COUNT=$((RETRY_COUNT + 1))
        echo -e "${YELLOW}⏳ Container not ready, retrying... ($RETRY_COUNT/$MAX_RETRIES)${NC}"
        sleep 5
    fi
done

# Handle rollback if containers failed to start properly
if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
    echo -e "${RED}❌ Container status check failed, rolling back...${NC}"
    
    # Simple rollback - tag old images back
    if [ "$OLD_SERVER_IMAGE_ID" != "$NEW_SERVER_IMAGE_ID" ] && [ ! -z "$OLD_SERVER_IMAGE_ID" ]; then
        docker tag $OLD_SERVER_IMAGE_ID $SERVER_URI:latest
        echo -e "${YELLOW}🔄 Restored old server image${NC}"
    fi
    
    if [ "$OLD_RUNNER_IMAGE_ID" != "$NEW_RUNNER_IMAGE_ID" ] && [ ! -z "$OLD_RUNNER_IMAGE_ID" ]; then
        docker tag $OLD_RUNNER_IMAGE_ID $RUNNER_URI:{{RUNNER_VERSION}}
        echo -e "${YELLOW}🔄 Restored old runner image${NC}"
    fi
    
    # Restart with old images
    docker-compose up -d
    echo -e "${YELLOW}🔄 Rollback completed${NC}"
    echo -e "${RED}❌ Update failed${NC}"
    exit 1
fi

# Final container status verification
echo -e "${YELLOW}🔍 Final container status check...${NC}"
sleep 10

if docker-compose ps | grep -q "Up" && docker ps | grep -q "{{SERVER_CONTAINER_NAME}}"; then
    echo -e "${GREEN}✅ Final container status check successful!${NC}"
else
    echo -e "${RED}❌ Final container status check failed${NC}"
    exit 1
fi

# Cleanup old Docker images to save disk space
echo -e "${YELLOW}🧹 Cleaning up old images...${NC}"
docker image prune -f

# Get EC2 instance public IP for display
PUBLIC_IP=$(curl -s http://checkip.amazonaws.com)

# Display successful update information
echo -e "${GREEN}🎉 Update successful!${NC}"
echo ""
echo -e "${GREEN}📊 Update Result:${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌐 Application URL: http://$PUBLIC_IP:{{APP_PORT}}"
echo "📋 Service Status:  docker-compose ps"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Show current container status
echo ""
echo -e "${YELLOW}📦 Container Status:${NC}"
docker-compose ps

# Show recent application logs
echo ""
echo -e "${YELLOW}📜 Recent Logs:${NC}"
docker-compose logs --tail=10 {{MAIN_CONTAINER_NAME}}

# Display final success message and management commands
echo ""
echo -e "${GREEN}✅ Update completed!${NC}"
echo ""
echo -e "${YELLOW}🔧 Management Commands:${NC}"
echo "• View logs:               ~/check-logs.sh"
echo "• Restart services:        docker-compose restart"
echo "• Stop services:           docker-compose down"
echo "• Check system status:     ~/monitor.sh"