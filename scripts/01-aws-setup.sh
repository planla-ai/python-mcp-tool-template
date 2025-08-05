#!/bin/bash

# AWS Setup Script for {{PROJECT_DESCRIPTION}}
# This script sets up ECR repositories and IAM roles for the project
# Run this script locally (not on EC2) with AWS CLI configured

set -e

# Color codes for terminal output
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'

# Default configuration
AWS_REGION=${AWS_REGION:-{{DEFAULT_AWS_REGION}}}
ECR_REPOS=("{{SERVER_CONTAINER_NAME}}" "{{RUNNER_CONTAINER_NAME}}")
IAM_ROLE_NAME="ECR-Access-Role"
IAM_POLICY_NAME="ECR-Access-Policy"

echo -e "${GREEN}🚀 Setting up ECR & IAM for {{PROJECT_DESCRIPTION}} ${NC}"

# Check prerequisites
command -v aws >/dev/null || { echo -e "${RED}AWS CLI missing${NC}"; exit 1; }
aws sts get-caller-identity >/dev/null || { echo -e "${RED}Run 'aws configure' first${NC}"; exit 1; }

# Create ECR repositories for both server and runner images
echo -e "${YELLOW}Creating / verifying ECR repos...${NC}"
for repo in "${ECR_REPOS[@]}"; do
  aws ecr create-repository --repository-name "$repo" \
      --region "$AWS_REGION" --image-scanning-configuration scanOnPush=true \
      --encryption-configuration encryptionType=AES256 2>/dev/null || true
done

# Get repository URIs for later use
SERVER_URI=$(aws ecr describe-repositories --repository-names {{SERVER_CONTAINER_NAME}} \
           --region "$AWS_REGION" --query 'repositories[0].repositoryUri' --output text)
RUNNER_URI=$(aws ecr describe-repositories --repository-names {{RUNNER_CONTAINER_NAME}} \
           --region "$AWS_REGION" --query 'repositories[0].repositoryUri' --output text)

echo -e "${GREEN}✅ SERVER ECR: $SERVER_URI${NC}"
echo -e "${GREEN}✅ RUNNER ECR: $RUNNER_URI${NC}"

# Create IAM role for EC2 to access ECR
echo -e "${YELLOW}Creating / attaching IAM role${NC}"

# Create trust policy for EC2 service
cat >/tmp/trust.json <<EOF
{ "Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}
EOF

# Create IAM role (ignore if already exists)
aws iam create-role --role-name "$IAM_ROLE_NAME" \
    --assume-role-policy-document file:///tmp/trust.json 2>/dev/null || true

# Create ECR access policy
cat >/tmp/policy.json <<EOF
{ "Version":"2012-10-17","Statement":[
  {"Effect":"Allow","Action":[
    "ecr:GetDownloadUrlForLayer","ecr:BatchGetImage","ecr:GetAuthorizationToken",
    "ecr:BatchCheckLayerAvailability"],"Resource":"*"}]}
EOF

# Create policy (ignore if already exists)
aws iam create-policy --policy-name "$IAM_POLICY_NAME" \
    --policy-document file:///tmp/policy.json 2>/dev/null || true

# Attach policy to role
aws iam attach-role-policy --role-name "$IAM_ROLE_NAME" \
    --policy-arn arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):policy/$IAM_POLICY_NAME

# Create instance profile for EC2
aws iam create-instance-profile --instance-profile-name "$IAM_ROLE_NAME" 2>/dev/null || true
aws iam add-role-to-instance-profile --instance-profile-name "$IAM_ROLE_NAME" --role-name "$IAM_ROLE_NAME" 2>/dev/null || true

# Save configuration to .env.aws file for other scripts
cat > .env.aws <<EOF
AWS_REGION=$AWS_REGION
SERVER_URI=$SERVER_URI
RUNNER_URI=$RUNNER_URI
IAM_ROLE_NAME=$IAM_ROLE_NAME
EOF

echo -e "${GREEN}🎉 AWS bootstrap complete. File '.env.aws' created.${NC}"