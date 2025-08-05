#!/bin/bash

# Docker helper script for {{PROJECT_DESCRIPTION}}

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if Docker is running
check_docker() {
    if ! docker info > /dev/null 2>&1; then
        print_error "Docker is not running. Please start Docker Desktop or Docker daemon."
        exit 1
    fi
    print_success "Docker is running"
}

# Function to build server image
build_server() {
    print_status "Building server image..."
    docker build -f docker/Dockerfile.server -t {{SERVER_CONTAINER_NAME}}:latest .
    print_success "Server image built successfully"
}

# Function to build runner image
build_runner() {
    print_status "Building runner image..."
    docker build -f docker/Dockerfile.runner -t {{RUNNER_CONTAINER_NAME}}:latest .
    print_success "Runner image built successfully"
}

# Function to build both images
build_all() {
    build_server
    build_runner
}

# Function to build with secrets (for corporate environments)
build_secure() {
    print_status "Building with build secrets..."
    
    # Check for credential files
    SECRETS=""
    if [ -f "pip.conf" ]; then
        SECRETS="$SECRETS --secret id=pip-conf,src=pip.conf"
        print_status "Using pip.conf as build secret"
    fi
    if [ -f ".pypirc" ]; then
        SECRETS="$SECRETS --secret id=pypirc,src=.pypirc"
        print_status "Using .pypirc as build secret"
    fi
    if [ -f ".netrc" ]; then
        SECRETS="$SECRETS --secret id=netrc,src=.netrc"
        print_status "Using .netrc as build secret"
    fi
    
    # Build server with secrets
    print_status "Building secure server image..."
    docker build $SECRETS -f docker/Dockerfile.server -t {{SERVER_CONTAINER_NAME}}:secure .
    
    # Build runner with secrets
    print_status "Building secure runner image..."
    docker build $SECRETS -f docker/Dockerfile.runner -t {{RUNNER_CONTAINER_NAME}}:secure .
    
    print_success "Secure images built successfully"
}

# Function to start services with docker-compose
start_services() {
    print_status "Starting {{PROJECT_DESCRIPTION}} with docker-compose..."
    if [ ! -f "docker-compose.yml" ]; then
        print_error "docker-compose.yml not found. Please run from project root."
        exit 1
    fi
    docker-compose up -d
    print_success "Services started successfully"
    print_status "Server available at: http://localhost:{{APP_PORT}}"
}

# Function to stop services
stop_services() {
    print_status "Stopping services..."
    docker-compose down 2>/dev/null || true
    print_success "Services stopped"
}

# Function to restart services
restart_services() {
    stop_services
    start_services
}

# Function to run server container standalone
run_server() {
    print_status "Starting server container..."
    docker run -d \
        --name {{SERVER_CONTAINER_NAME}} \
        -p {{APP_PORT}}:{{APP_PORT}} \
        -e HOST=0.0.0.0 \
        -e PORT={{APP_PORT}} \
        -e TRANSPORT=streamable-http \
        -v /var/run/docker.sock:/var/run/docker.sock \
        --rm \
        {{SERVER_CONTAINER_NAME}}:latest
    print_success "Server container started on port {{APP_PORT}}"
}

# Function to show logs
show_logs() {
    local service_name=${1:-"{{MAIN_CONTAINER_NAME}}"}
    print_status "Showing logs for $service_name..."
    case "$service_name" in
        "server"|"{{MAIN_CONTAINER_NAME}}")
        if docker-compose ps | grep -q {{MAIN_CONTAINER_NAME}}; then
            docker-compose logs -f {{MAIN_CONTAINER_NAME}}
        else
            print_error "Service not running. Start with 'docker-compose up -d'"
        fi
        ;;
        "all")
        docker-compose logs -f
        ;;
        *)
        print_error "Invalid service name. Use 'server', '{{MAIN_CONTAINER_NAME}}', or 'all'"
        ;;
    esac
}

# Function to clean up
cleanup() {
    print_status "Cleaning up Docker resources..."
    docker system prune -f
    docker image prune -f
    print_success "Cleanup completed"
}

# Function to check Python version in containers
check_version() {
    print_status "Checking Python version in containers..."
    
    if docker ps | grep -q {{SERVER_CONTAINER_NAME}}; then
        echo "Server container Python version:"
        docker exec {{SERVER_CONTAINER_NAME}} python --version
        echo "Server container packages:"
        docker exec {{SERVER_CONTAINER_NAME}} pip list | head -10
    else
        print_warning "Server container is not running"
    fi
}

# Function to enter container shell
shell() {
    local container_name=${1:-"{{SERVER_CONTAINER_NAME}}"}
    
    if docker ps | grep -q $container_name; then
        print_status "Entering $container_name shell..."
        docker exec -it $container_name bash
    else
        print_error "Container $container_name is not running"
        print_status "Available containers:"
        docker ps --format "table {{.Names}}\t{{.Status}}"
    fi
}

# Function to show container status
status() {
    print_status "Container status:"
    docker-compose ps 2>/dev/null || docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    
    echo ""
    print_status "Image information:"
    docker images | grep -E "(internal-tools|REPOSITORY)" || true
}

# Function to test MCP server
test_server() {
    print_status "Testing MCP server..."
    
    if ! docker ps | grep -q {{SERVER_CONTAINER_NAME}}; then
        print_error "Server is not running. Start it first with: $0 start"
        exit 1
    fi
    
    # Test health endpoint
    if curl -f http://localhost:{{APP_PORT}} > /dev/null 2>&1; then
        print_success "Server is responding"
    else
        print_warning "Server might not be ready yet"
    fi
    
    # Show recent logs
    print_status "Recent server logs:"
    docker-compose logs --tail=10 {{MAIN_CONTAINER_NAME}} 2>/dev/null || docker logs --tail=10 {{SERVER_CONTAINER_NAME}}
}

# Function to show help
show_help() {
    echo "Docker Helper Script for {{PROJECT_DESCRIPTION}} "
    echo ""
    echo "Usage: $0 [COMMAND]"
    echo ""
    echo "Commands:"
    echo "  check           Check if Docker is running"
    echo "  build-server    Build server image only"
    echo "  build-runner    Build runner image only"
    echo "  build-all       Build both server and runner images"
    echo "  build-secure    Build with secrets (for corporate environments)"
    echo "  start           Start services with docker-compose"
    echo "  stop            Stop services"
    echo "  restart         Restart services"
    echo "  run-server      Run server container standalone"
    echo "  logs [service]  Show logs (server/all)"
    echo "  shell [name]    Enter container shell"
    echo "  status          Show container and image status"
    echo "  test            Test MCP server"
    echo "  version         Check Python version in containers"
    echo "  cleanup         Clean up Docker resources"
    echo "  help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 build-all       # Build both images"
    echo "  $0 start           # Start with docker-compose"
    echo "  $0 logs server     # Show server logs"
    echo "  $0 shell           # Enter server container"
    echo "  $0 test            # Test server health"
    echo "  $0 build-secure    # Build with corporate secrets"
}

# Main script logic
case "${1:-help}" in
    "check")
        check_docker
        ;;
    "build-server")
        check_docker
        build_server
        ;;
    "build-runner")
        check_docker
        build_runner
        ;;
    "build-all")
        check_docker
        build_all
        ;;
    "build-secure")
        check_docker
        build_secure
        ;;
    "start")
        check_docker
        start_services
        ;;
    "stop")
        check_docker
        stop_services
        ;;
    "restart")
        check_docker
        restart_services
        ;;
    "run-server")
        check_docker
        run_server
        ;;
    "logs")
        show_logs "$2"
        ;;
    "shell")
        shell "$2"
        ;;
    "status")
        status
        ;;
    "test")
        test_server
        ;;
    "version")
        check_version
        ;;
    "cleanup")
        check_docker
        cleanup
        ;;
    "help"|*)
        show_help
        ;;
esac