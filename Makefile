# Python Tool Calling Agent Makefile

# Default target
.PHONY: help
help:
	@echo "Available commands:"
	@echo "  build          - Build both mcp-server and internal-tools-runner"
	@echo "  build-server   - Build only the mcp-server"
	@echo "  build-runner   - Build only the internal-tools-runner"
	@echo "  start-server   - Start the MCP server"
	@echo "  stop-server    - Stop the MCP server"
	@echo "  restart-server - Restart the MCP server"
	@echo "  test           - Run the test client"
	@echo "  test-sse       - Run test with SSE transport"
	@echo "  test-http      - Run test with HTTP transport"
	@echo "  logs           - View server logs"
	@echo "  logs-follow    - Follow server logs in real-time"
	@echo "  clean          - Clean up Docker containers and images"
	@echo "  install        - Install Python dependencies"

# Build commands
.PHONY: build
build: build-server build-runner

.PHONY: build-server
build-server:
	@echo "Building mcp-server..."
	docker-compose build mcp-server

.PHONY: build-runner
build-runner:
	@echo "Building internal-tools-runner..."
	docker-compose build internal-tools-runner

# Server commands
.PHONY: start-server
start-server:
	@echo "Starting MCP server..."
	docker-compose up mcp-server -d

.PHONY: stop-server
stop-server:
	@echo "Stopping MCP server..."
	docker-compose down

.PHONY: restart-server
restart-server: stop-server start-server

.PHONY: logs
logs:
	@echo "Viewing server logs..."
	docker-compose logs mcp-server

.PHONY: logs-follow
logs-follow:
	@echo "Following server logs..."
	docker-compose logs -f mcp-server

# Test commands
.PHONY: test
test:
	@echo "Running test client..."
	python tests/test_client.py

.PHONY: test-sse
test-sse:
	@echo "Running test with SSE transport..."
	@echo "Make sure TRANSPORT=sse in .env file"
	python tests/test_client.py

.PHONY: test-http
test-http:
	@echo "Running test with HTTP transport..."
	@echo "Make sure TRANSPORT=streamable-http in .env file"
	python tests/test_client.py

# Development commands
.PHONY: install
install:
	@echo "Installing Python dependencies..."
	pip install -r requirements.txt

.PHONY: clean
clean:
	@echo "Cleaning up Docker containers and images..."
	docker-compose down --rmi all --volumes --remove-orphans
	docker system prune -f