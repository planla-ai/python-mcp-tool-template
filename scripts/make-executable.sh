#!/bin/bash

# Make all scripts executable

echo "🔧 Making all scripts executable..."

chmod +x scripts/01-aws-setup.sh
chmod +x scripts/02-build-push.sh
chmod +x scripts/03-ec2-setup.sh
chmod +x scripts/04-deploy.sh
chmod +x scripts/05-update.sh

echo "✅ All scripts are now executable!"
echo ""
echo "📋 Available scripts:"
echo "• 01-aws-setup.sh    - Setup AWS ECR and IAM (Run LOCAL)"
echo "• 02-build-push.sh   - Build and push Docker image (Run LOCAL)"
echo "• 03-ec2-setup.sh    - Setup EC2 instance (Run on EC2)"
echo "• 04-deploy.sh       - Deploy application (Run on EC2)"
echo "• 05-update.sh       - Update application (Run on EC2)" 
