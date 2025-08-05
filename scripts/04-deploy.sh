#!/bin/bash

# Final Deployment Script for {{PROJECT_DESCRIPTION}}
# This script deploys the application on EC2 instance
# Run this script on EC2 after copying .env and docker-compose.yml

set -e

# Color codes for terminal output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🚀 Starting {{PROJECT_DESCRIPTION}} Deployment...${NC}"

# Check if required configuration files exist
if [ ! -f ".env" ] || [ ! -f "docker-compose.yml" ]; then
    echo -e "${RED}❌ Required files not found. Make sure .env and docker-compose.yml exist in current directory.${NC}"
    exit 1
fi

# Load environment variables from .env file
source .env

# Display deployment configuration
echo -e "${YELLOW}📋 Deployment Configuration:${NC}"
echo "Application: {{PROJECT_DESCRIPTION}}"
echo "AWS Region: $AWS_REGION"
echo "Server Image: $SERVER_URI:latest"
echo "Runner Image: $RUNNER_URI:{{RUNNER_VERSION}}"

# Check prerequisites and system requirements
echo -e "${YELLOW}🔍 Checking prerequisites...${NC}"

# Verify Docker is installed and running
if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker not found. Please run 03-ec2-setup.sh first.${NC}"
    exit 1
fi

# Verify Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}❌ Docker Compose not found. Please run 03-ec2-setup.sh first.${NC}"
    exit 1
fi

# Verify AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI not found. Please run 03-ec2-setup.sh first.${NC}"
    exit 1
fi

# Check if user is in docker group (for permissions)
if ! groups | grep -q docker; then
    echo -e "${YELLOW}⚠️  You are not in docker group. Applying group change...${NC}"
    newgrp docker << EOF
exec "$0" "$@"
EOF
    exit 0
fi

# Verify EC2 instance has proper IAM role for ECR access
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo -e "${RED}❌ AWS credentials not found. Make sure IAM role is configured on EC2 instance.${NC}"
    echo -e "${YELLOW}💡 Solution: Attach IAM role to EC2 instance (ECR-Access-Role)${NC}"
    exit 1
fi

# Validate required environment variables
echo -e "${YELLOW}🔍 Checking environment variables...${NC}"
if [ -z "$AWS_REGION" ]; then
    echo -e "${RED}❌ AWS_REGION not defined${NC}"
    exit 1
fi

if [ -z "$SERVER_URI" ]; then
    echo -e "${RED}❌ SERVER_URI not defined${NC}"
    exit 1
fi

if [ -z "$RUNNER_URI" ]; then
    echo -e "${RED}❌ RUNNER_URI not defined${NC}"
    exit 1
fi

# Extract ECR registry URL from SERVER_URI
ECR_REGISTRY=$(echo $SERVER_URI | cut -d'/' -f1)

# Login to ECR to pull private images
echo -e "${YELLOW}🔐 Logging into ECR...${NC}"
aws ecr get-login-password --region $AWS_REGION | \
docker login --username AWS --password-stdin $ECR_REGISTRY

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ ECR login failed${NC}"
    exit 1
fi

# Pull latest Docker images from ECR
echo -e "${YELLOW}📥 Pulling Docker images...${NC}"

# Pull server image
docker pull $SERVER_URI:latest

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Server image pull failed${NC}"
    exit 1
fi

# Pull runner image
docker pull $RUNNER_URI:{{RUNNER_VERSION}}

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Runner image pull failed${NC}"
    exit 1
fi

# Stop any existing containers gracefully
echo -e "${YELLOW}🛑 Stopping existing containers...${NC}"
docker-compose down 2>/dev/null || true

# Start services using docker-compose
echo -e "${YELLOW}🚀 Starting services...${NC}"
docker-compose up -d

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Failed to start services${NC}"
    exit 1
fi

# Wait for services to initialize
echo -e "${YELLOW}⏳ Services starting... (30 seconds)${NC}"
sleep 30


# Health check
#echo -e "${YELLOW}🏥 Running health check...${NC}"
#MAX_RETRIES=5
#RETRY_COUNT=0

#while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
#    if curl -f http://localhost/internal/test/health > /dev/null 2>&1; then
#        echo -e "${GREEN}✅ Health check successful!${NC}"
#        break
#    else
#        RETRY_COUNT=$((RETRY_COUNT + 1))
#        echo -e "${YELLOW}⏳ Health check failed, retrying... ($RETRY_COUNT/$MAX_RETRIES)${NC}"
#        sleep 10
#    fi
#done


#if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
#    echo -e "${RED}❌ Health check failed${NC}"
#    echo -e "${YELLOW}📋 Checking logs...${NC}"
#    docker-compose logs --tail=20
#    exit 1
#fi

# Get instance public IP
PUBLIC_IP=$(curl -s http://checkip.amazonaws.com)

# Display deployment success information
echo -e "${GREEN}🎉 Deployment successful!${NC}"
echo ""
echo -e "${GREEN}📊 Deployment Information:${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌐 Application URL: http://$PUBLIC_IP"
#echo "📋 Health Check:    http://$PUBLIC_IP/internal/test/health"
#echo "📚 API Docs:        http://$PUBLIC_IP/api-docs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Show current container status
echo ""
echo -e "${YELLOW}📦 Container Status:${NC}"
docker-compose ps

# Show recent application logs
echo ""
echo -e "${YELLOW}📜 Recent Logs:${NC}"
docker-compose logs --tail=10

# Setup systemd service for automatic startup
echo -e "${YELLOW}⚙️  Creating systemd service...${NC}"
sudo tee /etc/systemd/system/{{PROJECT_NAME}}.service > /dev/null << EOF
[Unit]
Description={{PROJECT_DESCRIPTION}}
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=$(pwd)
ExecStart=/usr/local/bin/docker-compose up -d
ExecStop=/usr/local/bin/docker-compose down
TimeoutStartSec=0

[Install]
WantedBy=multi-user.target
EOF

# Enable systemd service
sudo systemctl daemon-reload
sudo systemctl enable {{PROJECT_NAME}}

# Create log monitoring script
echo -e "${YELLOW}📊 Setting up log monitoring...${NC}"
cat > ~/check-logs.sh << 'EOF'
#!/bin/bash
echo "=== {{PROJECT_DESCRIPTION}} Logs ==="
docker-compose logs --tail=30 {{MAIN_CONTAINER_NAME}}
EOF
chmod +x ~/check-logs.sh

# Create ECR token auto-renewal script
echo -e "${YELLOW}🔄 Setting up ECR token auto-renewal...${NC}"
cat > ~/renew-ecr-token.sh << EOF
#!/bin/bash
cd $(pwd)
aws ecr get-login-password --region $AWS_REGION | \
docker login --username AWS --password-stdin $ECR_REGISTRY
EOF
chmod +x ~/renew-ecr-token.sh

# Add ECR token renewal to crontab (every 11 hours)
(crontab -l 2>/dev/null; echo "0 */11 * * * ~/renew-ecr-token.sh") | crontab -

# Display final success message and management commands
echo ""
echo -e "${GREEN}🎊 Deployment completed!${NC}"
echo ""
echo -e "${YELLOW}🔧 Management Commands:${NC}"
echo "• View logs:               ~/check-logs.sh"
echo "• Restart services:        docker-compose restart"
echo "• Stop services:           docker-compose down"
echo "• Check system status:     ~/monitor.sh"
echo ""
echo -e "${YELLOW}📱 Test Commands:${NC}"
#echo "curl http://$PUBLIC_IP/internal/test/health"
#echo "curl http://$PUBLIC_IP/api-docs" 
