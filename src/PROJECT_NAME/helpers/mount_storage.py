import os
import subprocess
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

def check_storage_api_key(company_id, s3_credentials):
    company_storages_is_default=1
    if int(company_storages_is_default) == 1:
        try:
            # s3_credentials should always be a dict at this point
            if not isinstance(s3_credentials, dict):
                print(f"Error - Expected dict, got {type(s3_credentials)}")
                return {
                    'success': False,
                    'message': "Invalid credentials format - expected dict",
                }

            S3_IAM_USER_ACCESS_KEY = s3_credentials['S3_IAM_USER_ACCESS_KEY']
            S3_IAM_USER_SECRET_ACCESS_KEY = s3_credentials['S3_IAM_USER_SECRET_ACCESS_KEY']
            S3_REGION = s3_credentials['S3_REGION']
            S3_BUCKET_NAME = s3_credentials['S3_BUCKET_NAME']
            
            passwd_file_dir = f"/s3-keys/{company_id}"
            passwd_file_path = f"{passwd_file_dir}/passwd-s3fs"
            mount_point = f"/s3-mounts/{S3_BUCKET_NAME}"

            unmount_command = f"fusermount -uz {mount_point}"
            process = subprocess.Popen(
                unmount_command, shell=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            stdout, stderr = process.communicate()

            if process.returncode != 0:
                print(f"Could not unmount: {unmount_command}")
                print(f"stdout: {stdout.decode()}")
                print(f"stderr: {stderr.decode()}")

            commands = [
                f"mkdir -p {passwd_file_dir}",
                f"echo \"{S3_IAM_USER_ACCESS_KEY}:{S3_IAM_USER_SECRET_ACCESS_KEY}\" > {passwd_file_path}",
                f"chmod 600 {passwd_file_path}",
                f"chown root:root {passwd_file_path}", # safe mount: it runs only on server container (not on host system)
                f"mkdir -p {mount_point}",
                f"chmod 777 {mount_point}",
                f"s3fs {S3_BUCKET_NAME} {mount_point} -o allow_other -o default_permissions -o nonempty -o passwd_file={passwd_file_path} -o umask=000"
            ]

            print("Starting S3 connection setup")

            for command in commands:
                print(f"Executing command: {command}")
                process = subprocess.Popen(
                    command, shell=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                stdout, stderr = process.communicate()

                if process.returncode != 0:
                    print(f"Error executing command: {command}")
                    print(f"stdout: {stdout.decode()}")
                    print(f"stderr: {stderr.decode()}")
                    return {
                        'success': False,
                        'message': stderr.decode(),
                    }

            print("S3 connection setup completed successfully")
            return {
                'success': True,
                'message': "S3 connection setup completed successfully",
            }

        except Exception as e:
            print(f"Exception: {str(e)}")
            return {
                'success': False,
                'message': str(e),
            }
    else:
        print(f"The is_default value of company {company_id} is not valid")
        return {
            'success': False,
            'message': "The credentials are not valid. Check your credentials and try again!",
        }