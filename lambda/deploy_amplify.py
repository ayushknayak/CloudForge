
import json
import os
import time
import urllib.request
import zipfile
from io import BytesIO

import boto3

s3 = boto3.client("s3")
amplify = boto3.client("amplify")
codepipeline = boto3.client("codepipeline")

APP_ID = os.environ["AMPLIFY_APP_ID"]
BRANCH = os.environ.get("AMPLIFY_BRANCH", "main")


def lambda_handler(event, context):
    job = event["CodePipeline.job"]
    job_id = job["id"]

    try:
        # 1. Get the exact approved build artifact
        artifacts = job["data"]["inputArtifacts"]
        artifact = next(
            a for a in artifacts
            if a["name"] == "BuildArtifact"
        )

        location = artifact["location"]["s3Location"]
        bucket = location["bucketName"]
        key = location["objectKey"]

        response = s3.get_object(
            Bucket=bucket,
            Key=key
        )
        zip_bytes = response["Body"].read()

        # 2. Verify required website files
        with zipfile.ZipFile(BytesIO(zip_bytes)) as z:
            names = set(z.namelist())

            if "index.html" not in names:
                raise ValueError(
                    "Build artifact is missing index.html"
                )

            if not any(n.endswith(".js") for n in names):
                raise ValueError(
                    "Build artifact is missing JavaScript"
                )

        # 3. Create Amplify deployment
        deployment = amplify.create_deployment(
            appId=APP_ID,
            branchName=BRANCH
        )

        upload_url = deployment["zipUploadUrl"]
        amplify_job_id = deployment["jobId"]

        # 4. Upload approved build ZIP
        request = urllib.request.Request(
            upload_url,
            data=zip_bytes,
            method="PUT"
        )

        with urllib.request.urlopen(
            request,
            timeout=45
        ) as result:
            if result.status not in (200, 201, 204):
                raise RuntimeError(
                    f"ZIP upload failed: {result.status}"
                )

        # 5. Start Amplify deployment
        amplify.start_deployment(
            appId=APP_ID,
            branchName=BRANCH,
            jobId=amplify_job_id
        )

        # 6. Verify actual Amplify job result
        deadline = time.monotonic() + 180

        while time.monotonic() < deadline:
            result = amplify.get_job(
                appId=APP_ID,
                branchName=BRANCH,
                jobId=amplify_job_id
            )

            status = result["job"]["summary"]["status"]

            if status == "SUCCEED":
                codepipeline.put_job_success_result(
                    jobId=job_id
                )

                return {
                    "status": "SUCCESS",
                    "amplify_job_id": amplify_job_id
                }

            if status in ("FAILED", "CANCELLED"):
                raise RuntimeError(
                    f"Amplify deployment {status}"
                )

            time.sleep(5)

        raise TimeoutError(
            "Amplify deployment verification timed out"
        )

    except Exception as exc:
        print(f"Deployment failed: {exc}")

        codepipeline.put_job_failure_result(
            jobId=job_id,
            failureDetails={
                "type": "JobFailed",
                "message": str(exc)[:1000]
            }
        )

        raise
