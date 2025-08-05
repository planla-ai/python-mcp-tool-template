import os
from typing import List


def convert_to_container_path(file_path: str, s3_root: str, bucket_name: str) -> str:
    """
    Convert various file path formats to container mount path format.
    
    Args:
        file_path: Input file path in various formats
        s3_root: Container mount root (e.g., /s3-mounts/company-365)
        bucket_name: S3 bucket name for pattern matching (e.g., company-365)
        
    Returns:
        Container-compatible path
        
    Examples:
        - "/s3-mounts/company-365/file.csv" -> "/s3-mounts/company-365/file.csv"
        - "company-365/subfolder/file.csv" -> "/s3-mounts/company-365/subfolder/file.csv"
        - "subfolder/file.csv" -> "/s3-mounts/company-365/subfolder/file.csv"
        - "file.csv" -> "/s3-mounts/company-365/file.csv"
    """
    print(f"\nProcessing file path: {file_path}", flush=True)
    
    # Already full container path
    if file_path.startswith("/s3-mounts/"):
        print(f"  -> Already container path: {file_path}", flush=True)
        return file_path
    
    # Bucket prefix path (company-365/subfolder/file.csv)
    bucket_prefix = f"{bucket_name}/"
    if file_path.startswith(bucket_prefix):
        relative_path = file_path[len(bucket_prefix):]
        container_path = f"{s3_root}/{relative_path}"
        print(f"  -> Bucket prefix removed: {container_path}", flush=True)
        return container_path
    
    # Relative path or filename
    if not file_path.startswith("/"):
        container_path = f"{s3_root}/{file_path}"
        print(f"  -> Relative path: {container_path}", flush=True)
        return container_path
    
    # Absolute path - try to extract relative part
    if bucket_name in file_path:
        idx = file_path.find(bucket_name)
        if idx != -1:
            relative_path = file_path[idx + len(bucket_name):].lstrip("/")
            container_path = f"{s3_root}/{relative_path}"
            print(f"  -> Extracted from absolute path: {container_path}", flush=True)
            return container_path
    
    # Fallback: use filename only
    filename = os.path.basename(file_path)
    container_path = f"{s3_root}/{filename}"
    print(f"  -> Fallback filename: {container_path}", flush=True)
    return container_path


def convert_file_paths_to_container_format(file_paths: List[str], s3_root: str, bucket_name: str) -> List[str]:
    """
    Convert a list of file paths to container format.
    
    Args:
        file_paths: List of file paths in various formats
        s3_root: Container mount root (e.g., /s3-mounts/company-365)
        bucket_name: S3 bucket name for pattern matching (e.g., company-365)
        
    Returns:
        List of container-compatible paths
    """
    container_paths = [convert_to_container_path(path, s3_root, bucket_name) for path in file_paths]
    print(f"\nContainer file paths: {container_paths}", flush=True)
    return container_paths 