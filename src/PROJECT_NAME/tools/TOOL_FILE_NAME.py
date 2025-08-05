import os
import json
import urllib.parse
from typing import List, Union, Dict, Any
from {{PROJECT_NAME}}.helpers.mount_storage import check_storage_api_key
from {{PROJECT_NAME}}.helpers.path_converter import convert_file_paths_to_container_format
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# TODO: Customize this tool description for your specific use case
def {{TOOL_NAME}}({{TOOL_PARAMETERS}}) -> Union[Dict[str, Any], str]:
    """
    TODO: Add your tool functiondescription here.
    
    This is a generic tool template. Customize it for your specific use case:
    - Modify function parameters as needed
    - Implement your business logic
    - Choose your storage/execution method
    - Update return types and error handling
    
    Args:
        TODO: Define your function parameters here
        
    Returns:
        TODO: Define your return format here
        
    Example usage:
        TODO: Add usage examples for your tool
    """

    # =================================================================
    # EXAMPLE FUNCTION SIGNATURE
    # =================================================================
    """
    def run_python_analysis(file_paths: List[str], analysis_code: str, storage_credentials: Union[dict, str], company_id: int) -> dict | str:
        """Example function signature for data analysis tool"""
        pass
    """
    
    # TODO: Add your parameter validation logic here
    print(f"\n🔧 Starting {{TOOL_NAME}} execution...", flush=True)
    
    # =================================================================
    # TEMPLATE SECTION 1: CREDENTIAL HANDLING (S3 Example)
    # TODO: Modify or remove this section based on your storage needs
    # =================================================================
    
    # Example: S3 credential handling (modify as needed)
    """
    if isinstance(storage_credentials, str):
        try:
            decoded_credentials = urllib.parse.unquote(storage_credentials)
            storage_credentials = json.loads(decoded_credentials)
            print(f"Debug - Decoded credentials: {storage_credentials}")
        except json.JSONDecodeError as e:
            print(f"JSON decode error: {e}")
            return {'success': False, 'message': "Invalid credentials format"}
    
    # Validate storage credentials
    check_result = check_storage_api_key(company_id, storage_credentials)
    if not check_result['success']:
        print(f"Storage credentials error: {check_result['message']}")
        return check_result
    """
    
    # =================================================================
    # TEMPLATE SECTION 2: FILE PATH HANDLING (S3 Example)  
    # TODO: Modify or remove this section based on your file handling needs
    # =================================================================
    
    # Example: S3 file path conversion to mount container path (modify as needed)
    """
    bucket_name = storage_credentials.get('S3_BUCKET_NAME', f'company-{company_id}')
    s3_root = f"/s3-mounts/{bucket_name}"
    container_file_paths = convert_file_paths_to_container_format(file_paths, s3_root, bucket_name)
    print(f"Mount root: {s3_root}", flush=True)
    """
    
    # =================================================================
    # TEMPLATE SECTION 3: MAIN TOOL PROCESS
    # TODO: Modify or remove this section based on your tool execution needs
    # =================================================================
    
    # Example: Main tool process
    """
    pass
    """
