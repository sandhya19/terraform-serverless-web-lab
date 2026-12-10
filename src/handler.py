import json
import logging
import os

logger = logging.getLogger()
logger.setLevel(logging.INFO)

Environment = os.getenv("ENVIRONMENT", "dev")

def lambda_handler(event, context):
    request_id = getattr(context, "aws_request_id", "local-test")
    path = event.get("rawPath", "/")
    logger.info(json.dumps({"request_id": request_id, "path": path, "environment": Environment}))

    try:
        return {
            "statusCode": 200,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps(
                {"status": "OK",
                 "environment": Environment,
                 "path": path
            }),
        }
    except Exception as exc:
        logger.error(json.dumps({"request_id": request_id, "error": str(exc)}))
        return {
            "statusCode": 500,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"status": "ERROR", "message": str(exc)}),
        }

