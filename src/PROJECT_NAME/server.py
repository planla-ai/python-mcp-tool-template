import os
from mcp.server.fastmcp import FastMCP
from typing import List
from {{PROJECT_NAME}}.tools.{{TOOL_FILE_NAME}} import {{TOOL_NAME}}
from dotenv import load_dotenv

load_dotenv()
host = os.getenv("HOST")
port = int(os.getenv("PORT"))
transport = os.getenv("TRANSPORT")

# Create MCP server
mcp = FastMCP({{MCP_SERVER_NAME}}, host=host, port=port, stateless_http=True, json_response=True)

# Add tool to the server
mcp.tool(
    description="""TODO: Add Tool Description Here"""
)({{TOOL_NAME}})

def main():
    mcp.run(transport=transport)

if __name__ == "__main__":
    main()