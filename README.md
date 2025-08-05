# Python Tool Service Template

This is an MCP (Model Context Protocol) tool template project that can run either locally or on AWS EC2. It's a Python-based tool calling agent that uses MCP to execute custom tool tasks using Docker containers for secure execution.

## 🔧 Template Variables

⚠️ **Important Note**: After cloning this template project, you need to:
1. Define your own values for these variables based on your project needs
2. Search for these variable patterns (e.g., {{PROJECT_NAME}}) in all files
3. Replace them with your defined values
4. Make sure to update all occurrences to maintain consistency

Configure these variables when creating your tool service.
These are examples:

```yaml
PROJECT_DESCRIPTION: "Internal Tool Service"
SERVER_CONTAINER_NAME: "internal-tools-server"
RUNNER_CONTAINER_NAME: "internal-tools-runner" 
RUNNER_VERSION: "0.1"
PROJECT_NAME: "internal-tool-service"
MAIN_CONTAINER_NAME: "mcp-server"
MCP_SERVER_NAME: "Data-Analysis Tools"
TOOL_NAME: "run_python_analysis"
TOOL_FILE_NAME: "python_analysis"
APP_PORT: "8090"
DEFAULT_AWS_REGION: "us-east-1"
```

## 📝 Important Project Files and Usage

This project includes files for both local development and AWS deployment. Here's what you need to know:

### Docker Configuration
- **`Dockerfile.server`**: 
  - Main container configuration (Required)
  - Contains the MCP server and core functionality
  - Sufficient for simple tools that don't need isolated execution

- **`Dockerfile.runner`**: 
  - Secondary container configuration (Optional)
  - Use this if you need Docker-in-Docker architecture
  - Provides isolated execution environment for each tool call
  - Not required if your tool can run in a single container
  - Helpful when you need:
    - Isolated execution for security
    - Separate environments per tool call
    - Resource limits per execution

### Optional Helper Modules
- **`mount_storage.py`**: 
  - Use this if you need to connect to an AWS S3 bucket
  - Handles S3 credentials validation and bucket mounting
  - Not required if you don't need S3 integration

- **`path_converter.py`**: 
  - Use this if you need to work with files from S3 buckets
  - Handles file path conversion between local and container formats
  - Manages mounting and accessing S3 files in tool docker containers
  - Not required if you don't use S3 storage

### Testing and Development
- **`test_client.py`**: 
  - Quick local testing of your tool using OpenAI agent
  - Useful during development to test tool functionality
  - Not required for production deployment

### Environment and Docker Configuration
The project includes two versions of configuration files for different environments:

#### AWS Deployment
- **`.env`**: AWS-specific environment variables
- **`docker-compose.yml`**: AWS deployment configuration

#### Local Development
- **`.env.local`**: Local environment variables
- **`docker-compose-local.yml`**: Local development configuration

⚠️ **Important Note**: 
- Do NOT use both versions simultaneously
- Choose either AWS or Local configuration based on your environment
- Using both versions at the same time can cause conflicts

## 📁 Project Structure

```
├── src/
│   └── {{PROJECT_NAME}}/
│       ├── server.py                    # MCP server implementation
│       ├── tools/
│       │   └── {{TOOL_FILE_NAME}}.py    # Main tool implementation
│       └── helpers/ (Optional Modules)
│           ├── mount_storage.py         # For S3 bucket integration
│           ├── path_converter.py        # For S3 file handling
├── docker/
│   ├── Dockerfile.server               # Server container
│   └── Dockerfile.runner               # Runner container (Optional)
├── scripts/
│   ├── 01-aws-setup.sh                 # AWS infrastructure setup (Run on local)
│   ├── 02-build-push.sh                # Build and push images (Run on local)
│   ├── 03-ec2-setup.sh                 # EC2 instance setup (Create and save in EC2)
│   ├── 04-deploy.sh                    # Application deployment (Create and save in EC2)
│   ├── 05-update.sh                    # Update application (Create and save in EC2)
│   ├── build-push-quick.sh             # Quick build and push for development (Run on local)
│   ├── docker.sh                       # Docker helper script
│   └── make-executable.sh              # Make all scripts executable (Run on local)
├── tests/
│   ├── test_client.py                  # For local testing with OpenAI agent
├── requirements.txt                    # Python dependencies
└── README.md                          # This file
├── Configuration Files
│   ├── .env + docker-compose.yml        # For AWS deployment
│   └── .env.local + docker-compose-local.yml  # For local development
```

## 🏗️ Architecture Overview

### System Components
```
┌─────────────────────────────────────────────────────────────────┐
│                        EC2 Instance (Ubuntu)                    │
│  ┌─────────────────────────────────────────────────────────────┐│
│  │                    Docker Engine                            ││
│  │  ┌─────────────────────────┐┌─────────────────────────────┐ ││
│  │  │{{SERVER_CONTAINER_NAME}}││ {{RUNNER_CONTAINER_NAME}}   │ ││
│  │  │ (Always Running)        ││ (Created on Demand)         │ ││
│  │  │                         ││                             │ ││
│  │  │ • MCP Server            ││ • Python 3.12               │ ││
│  │  │ • FastAPI               ││ • Custom Libraries          │ ││
│  │  │ • Storage Mount         ││ • Tool Code                 │ ││
│  │  │ • Docker Client         ││ • Shared Volumes            │ ││
│  │  └─────────────────────────┘└─────────────────────────────┘ ││
│  │                                                             ││
│  │  Shared Volumes:                                            ││
│  │  • /tmp/s3-mounts:/s3-mounts:shared                         ││
│  │  • /var/run/docker.sock:/var/run/docker.sock                ││
│  └─────────────────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────────┘
```

### Data Flow
```
1. MCP Client → HTTP Request → EC2:8090
2. {{SERVER_CONTAINER_NAME}} container:
   - Receives tool parameters
   - Mounts storage if needed
   - Starts {{RUNNER_CONTAINER_NAME}} container
3. {{RUNNER_CONTAINER_NAME}} container:
   - Inherits volumes from server container
   - Executes custom tool code
   - Returns results
4. Server container → JSON response → MCP Client
```

### Container Workflow
```
┌─────────────┐    ┌──────────────────────────┐    ┌───────────────────────────┐
│ HTTP Client │    │ {{SERVER_CONTAINER_NAME}}│    │ {{RUNNER_CONTAINER_NAME}} │
│             │    │ (Always Running)         │    │ (On-Demand)               │
└─────────────┘    └──────────────────────────┘    └───────────────────────────┘  
       │                      │                         │
       │ POST /mcp/           │                         │
       │ tool_parameters      │                         │
       ├─────────────────────→│                         │
       │                      │                         │
       │                      │ 1. Validate params      │
       │                      │ 2. Setup environment    │
       │                      │ 3. Convert file paths   │
       │                      │                         │
       │                      │ docker run              │
       │                      │ --volumes-from server   │
       │                      ├────────────────────────→│
       │                      │                         │
       │                      │                         │ 4. Execute tool
       │                      │                         │ 5. Process data
       │                      │                         │    via shared mount
       │                      │                         │
       │                      │ JSON results            │
       │                      │←────────────────────────┤
       │                      │                         │
       │                      │ Container auto-cleanup  │
       │                      │ (--rm flag)             │
       │                      │                         ┼ (destroyed)
       │                      │                         
       │ JSON Response        │                         
       │←─────────────────────┤                         
       │                      │                         
```

## 📋 Prerequisites

- AWS Account with S3 and ECR access
- EC2 instance (Ubuntu 20.04+)
- Docker and Docker Compose
- AWS CLI configured with appropriate IAM roles

## 🔧 AWS Setup (Local Machine)

### 1. Setup AWS Infrastructure
```bash
# Make all scripts executable
./scripts/make-executable.sh

# Setup ECR repositories and IAM roles
./scripts/01-aws-setup.sh

# Build and push Docker images to ECR
./scripts/02-build-push.sh
```

This creates:
- ECR repositories: `{{SERVER_CONTAINER_NAME}}` and `{{RUNNER_CONTAINER_NAME}}` (NOTE: Runner container is optional)
- IAM role: `EC2-ECR-Access-Role` with ECR permissions
- `.env.aws` file with configuration

### Alternative Development Commands
```bash
# Quick build and push for development (faster)
./scripts/build-push-quick.sh

# Docker helper commands
./scripts/docker.sh build-all      # Build both images
./scripts/docker.sh start          # Start services
./scripts/docker.sh logs           # Show logs
./scripts/docker.sh test           # Test server
./scripts/docker.sh cleanup        # Clean up resources
```

## 🖥️ EC2 Setup and Deployment

### 1. EC2 Instance Setup
```bash
# Run on EC2 instance
./scripts/03-ec2-setup.sh
```
This installs:
- Docker and Docker Compose
- AWS CLI v2
- Essential system packages
- Firewall configuration
- Monitoring scripts

### 2. Deploy Application
```bash
# Copy .env and docker-compose.yml to EC2, then run:
./scripts/04-deploy.sh
```

### 3. Manual EC2 Configuration

**Critical manual steps that MUST be done in EC2 machine:**

```bash
# 1. Create mount directory on host (if using storage)
sudo mkdir -p /tmp/s3-mounts
sudo chmod 777 /tmp/s3-mounts

# 2. Create runner temp directory
sudo mkdir -p /home/ubuntu/{{PROJECT_NAME}}/runner_tmp
sudo chmod 777 /home/ubuntu/{{PROJECT_NAME}}/runner_tmp

# 3. Start Docker services
cd /home/ubuntu/{{PROJECT_NAME}}
sudo docker-compose up -d --build

# 4. Create mount directories in containers (if using storage)
sudo docker exec -it {{SERVER_CONTAINER_NAME}} mkdir -p /s3-mounts
```

## 📊 Testing

### MCP Integration Test
```bash
curl -X POST http://YOUR_SERVER_IP:{{APP_PORT}}/mcp/ \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{
    "jsonrpc": "2.0",
    "id": 1,
    "method": "tools/call",
    "params": {
      "name": "{{TOOL_NAME}}",
      "arguments": {
        "your_parameter": "your_value"
      }
    }
  }' 
```

## 🔄 Updates and Maintenance

### Update Application
```bash
# On EC2 instance
./scripts/05-update.sh
```

### Monitoring
```bash
# Check container status
sudo docker ps

# View logs
sudo docker logs -f {{SERVER_CONTAINER_NAME}}

# System monitoring
~/monitor.sh
```

### Cleanup
```bash
# Stop services
sudo docker-compose down

# Full cleanup
sudo docker system prune -a
```

## ⚙️ Configuration

### Environment Variables
```bash
# .env.aws file is automatically created in 01-aws-setup.sh
AWS_REGION=us-east-1
SERVER_URI=your-account.dkr.ecr.us-east-1.amazonaws.com/{{SERVER_CONTAINER_NAME}}
RUNNER_URI=your-account.dkr.ecr.us-east-1.amazonaws.com/{{RUNNER_CONTAINER_NAME}}
RUNNER_TMP_HOST_DIR=/home/ubuntu/{{PROJECT_NAME}}/runner_tmp
```

```bash
# .env file for local development
HOST_DATA_DIR=/Users/.../Documents/Projects/{{PROJECT_NAME}}/data
SERVER_CONTAINER_NAME={{SERVER_CONTAINER_NAME}}
RUNNER_TMP_HOST_DIR=/Users/.../Documents/Projects/{{PROJECT_NAME}}runner_tmp
DOCKER_IMAGE={{RUNNER_CONTAINER_NAME}}:{{RUNNER_VERSION}}
HOST=0.0.0.0
PORT=8080
TRANSPORT=streamable-http
```

```bash
# .env file for aws development
SERVER_CONTAINER_NAME={{SERVER_CONTAINER_NAME}}
RUNNER_TMP_HOST_DIR=/home/ubuntu/{{PROJECT_NAME}}/runner_tmp
DOCKER_IMAGE={{RUNNER_CONTAINER_NAME}}:{{RUNNER_VERSION}}
HOST=0.0.0.0
PORT=8080
TRANSPORT=streamable-http
```

### Docker Compose Key Settings
```yaml
volumes:
  - /tmp/s3-mounts:/s3-mounts:shared  # Critical for S3 access
  - /var/run/docker.sock:/var/run/docker.sock  # Docker-in-Docker
  - ${RUNNER_TMP_HOST_DIR}:/work:rw  # Code execution directory

cap_add:
  - SYS_ADMIN  # Required for FUSE mounting

devices:
  - /dev/fuse:/dev/fuse  # FUSE device access

security_opt:
  - apparmor:unconfined  # Required for S3FS operations
```

## 🚨 Important Notes

1. **Container Names**: Use `docker ps` to verify actual container names
2. **Path Format**: S3 files are mounted to `/s3-mounts/{bucket-name}/` format
3. **FUSE Requirements**: SYS_ADMIN capability and /dev/fuse access required
4. **Shared Volumes**: `:shared` flag is critical for container-to-container sharing
5. **Dynamic Mounting**: S3 buckets are mounted per request, not permanently
