#!/bin/bash

# EC2 Setup Script for {{PROJECT_DESCRIPTION}}
# Run this script on EC2 instance

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🚀 Starting EC2 Setup...${NC}"

# Check if running as root
if [ "$EUID" -eq 0 ]; then
    echo -e "${RED}❌ Do not run this script as root${NC}"
    exit 1
fi

# Check OS
if [ ! -f /etc/os-release ]; then
    echo -e "${RED}❌ Unsupported operating system${NC}"
    exit 1
fi

. /etc/os-release
if [ "$ID" != "ubuntu" ]; then
    echo -e "${RED}❌ This script is designed for Ubuntu only${NC}"
    exit 1
fi

echo -e "${YELLOW}📋 System Info:${NC}"
echo "OS: $PRETTY_NAME"
echo "User: $(whoami)"
echo "Instance ID: $(curl -s http://169.254.169.254/latest/meta-data/instance-id 2>/dev/null || echo 'N/A')"

# Update system
echo -e "${YELLOW}🔄 Updating system...${NC}"
sudo apt update && sudo apt upgrade -y

# Install essential packages
echo -e "${YELLOW}📦 Installing essential packages...${NC}"
sudo apt install -y \
    curl \
    wget \
    unzip \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release \
    jq \
    htop \
    tree

# Install Docker
if ! command -v docker &> /dev/null; then
    echo -e "${YELLOW}🐳 Installing Docker...${NC}"
    
    # Add Docker's official GPG key
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    
    # Add Docker repository
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Install Docker
    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
    
    # Add user to docker group
    sudo usermod -aG docker $USER
    
    # Enable Docker service
    sudo systemctl enable docker
    sudo systemctl start docker
    
    echo -e "${GREEN}✅ Docker installed${NC}"
else
    echo -e "${GREEN}✅ Docker already installed${NC}"
fi

# Install Docker Compose (standalone)
if ! command -v docker-compose &> /dev/null; then
    echo -e "${YELLOW}🔧 Installing Docker Compose...${NC}"
    
    # Get latest version
    DOCKER_COMPOSE_VERSION=$(curl -s https://api.github.com/repos/docker/compose/releases/latest | jq -r .tag_name)
    
    # Download and install
    sudo curl -L "https://github.com/docker/compose/releases/download/${DOCKER_COMPOSE_VERSION}/docker-compose-$(uname -s)-$(uname -m)" \
        -o /usr/local/bin/docker-compose
    
    sudo chmod +x /usr/local/bin/docker-compose
    
    echo -e "${GREEN}✅ Docker Compose installed: $DOCKER_COMPOSE_VERSION${NC}"
else
    echo -e "${GREEN}✅ Docker Compose already installed${NC}"
fi

# Install AWS CLI v2
if ! command -v aws &> /dev/null; then
    echo -e "${YELLOW}☁️  Installing AWS CLI...${NC}"
    
    # Download and install AWS CLI v2
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip awscliv2.zip
    sudo ./aws/install
    rm -rf awscliv2.zip aws/
    
    echo -e "${GREEN}✅ AWS CLI installed${NC}"
else
    echo -e "${GREEN}✅ AWS CLI already installed${NC}"
fi

# Configure firewall (UFW)
echo -e "${YELLOW}🔥 Configuring firewall...${NC}"
sudo ufw --force enable
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow {{APP_PORT}}/tcp  # App port (for direct access if needed)

echo -e "${GREEN}✅ Firewall configured${NC}"

# Setup automatic security updates
echo -e "${YELLOW}🔐 Setting up automatic security updates...${NC}"
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades

# Create application directory
echo -e "${YELLOW}📁 Creating application directory...${NC}"
mkdir -p ~/app
sudo mkdir -p /var/log/{{PROJECT_NAME}}

# Setup log rotation
sudo tee /etc/logrotate.d/{{PROJECT_NAME}} > /dev/null << EOF
/var/log/{{PROJECT_NAME}}/*.log {
    daily
    missingok
    rotate 7
    compress
    delaycompress
    notifempty
    create 644 ubuntu ubuntu
}
EOF

# Create monitoring script
cat > ~/monitor.sh << 'EOF'
#!/bin/bash
echo "=== System Status $(date) ==="
echo "Uptime: $(uptime)"
echo "Memory: $(free -h | grep Mem)"
echo "Disk: $(df -h / | tail -1)"
echo "Docker: $(docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}')"
echo "================================"
EOF
chmod +x ~/monitor.sh

# Setup periodic monitoring
(crontab -l 2>/dev/null; echo "*/5 * * * * ~/monitor.sh >> /var/log/{{PROJECT_NAME}}/monitor.log 2>&1") | crontab -

echo -e "${GREEN}✅ EC2 Setup completed!${NC}"
echo -e "${YELLOW}⚠️  Important: For changes to take effect, logout/login or run this command:${NC}"
echo -e "${YELLOW}    newgrp docker${NC}"
echo ""
echo -e "${YELLOW}📋 Next step: ./04-deploy.sh${NC}"
echo ""
echo -e "${YELLOW}🔧 Installed tools:${NC}"
docker --version
docker-compose --version
aws --version 
