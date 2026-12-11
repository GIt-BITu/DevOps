"""
ShopOps Serverless Incident & Configuration Change Handler (AWS Lambda)
Triggered via:
  1. Amazon SNS (CloudWatch Metric Alarms / CI/CD Notifications)
  2. Amazon EventBridge (EC2/EKS State & Configuration Change Events)

Actions:
  - Parses the incoming alarm or state/config change event.
  - Persists a structured record in cross-account DynamoDB (`shopops-incidents` in Account 1).
  - Archives the full JSON payload into Amazon S3 (`shopops-incidents-<acct3>`).
  - Forwards EventBridge configuration/state change events as formatted SNS email notifications.
"""

import json
import os
import uuid
from datetime import datetime, timezone
import boto3

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")
sns = boto3.client("sns")

INCIDENTS_TABLE = os.environ["INCIDENTS_TABLE"]
ARCHIVE_BUCKET = os.environ["ARCHIVE_BUCKET"]
SNS_TOPIC_ARN = os.environ.get("SNS_TOPIC_ARN", "")


def _persist_event(event_type: str, title: str, state: str, reason: str, region: str, payload: dict, timestamp: str):
    incident_id = str(uuid.uuid4())
    s3_key = f"incidents/{timestamp[:10]}/{event_type}/{incident_id}.json"

    record_doc = {
        "id": incident_id,
        "event_type": event_type,
        "timestamp": timestamp,
        "title": title,
        "state": state,
        "reason": reason,
        "region": region,
        "raw_payload": payload,
    }

    table = dynamodb.Table(INCIDENTS_TABLE)
    table.put_item(
        Item={
            "id": incident_id,
            "event_type": event_type,
            "timestamp": timestamp,
            "alarm_name": title,
            "state": state,
            "reason": reason[:1000],
            "region": region,
            "s3_key": s3_key,
        }
    )

    s3.put_object(
        Bucket=ARCHIVE_BUCKET,
        Key=s3_key,
        Body=json.dumps(record_doc, indent=2, default=str),
        ContentType="application/json",
    )

    return {"id": incident_id, "s3_key": s3_key, "title": title, "state": state}


def lambda_handler(event, context):
    processed = []
    now_iso = datetime.now(timezone.utc).isoformat()

    # Case 1: Triggered via Amazon SNS (CloudWatch Alarm or CI/CD Report)
    if "Records" in event:
        for record in event.get("Records", []):
            sns_msg = record.get("Sns", {})
            raw_message = sns_msg.get("Message", "{}")
            subject = sns_msg.get("Subject", "ShopOps Notification")
            timestamp = sns_msg.get("Timestamp") or now_iso

            try:
                alarm_data = json.loads(raw_message)
            except json.JSONDecodeError:
                alarm_data = {"raw_message": raw_message}

            alarm_name = alarm_data.get("AlarmName", subject)
            new_state = alarm_data.get("NewStateValue", alarm_data.get("status", "INFO"))
            reason = alarm_data.get("NewStateReason", alarm_data.get("summary", str(raw_message)))
            region = alarm_data.get("Region", os.environ.get("AWS_REGION", "us-east-1"))

            processed.append(
                _persist_event("sns_alarm", alarm_name, new_state, reason, region, alarm_data, timestamp)
            )

    # Case 2: Triggered directly by Amazon EventBridge (Status / Configuration Change)
    elif "detail-type" in event:
        detail_type = event.get("detail-type", "AWS Event")
        source = event.get("source", "aws.events")
        detail = event.get("detail", {})
        timestamp = event.get("time") or now_iso
        region = event.get("region", os.environ.get("AWS_REGION", "us-east-1"))

        state = detail.get("state", detail.get("status", detail.get("eventName", "CHANGED")))
        reason = f"Source={source} | DetailType={detail_type} | Detail={json.dumps(detail, default=str)}"
        result = _persist_event("config_change", detail_type, str(state), reason, region, event, timestamp)
        processed.append(result)

        if SNS_TOPIC_ARN:
            email_body = (
                f"ShopOps Configuration / State Change Notification\n"
                f"==================================================\n"
                f"Event ID   : {result['id']}\n"
                f"Timestamp  : {timestamp}\n"
                f"Source     : {source}\n"
                f"Event Type : {detail_type}\n"
                f"State      : {state}\n"
                f"Region     : {region}\n"
                f"S3 Archive : s3://{ARCHIVE_BUCKET}/{result['s3_key']}\n\n"
                f"Details:\n{json.dumps(detail, indent=2, default=str)}\n"
            )
            sns.publish(
                TopicArn=SNS_TOPIC_ARN,
                Subject=f"[ShopOps Config Change] {detail_type} - {state}"[:100],
                Message=email_body,
            )

    return {"statusCode": 200, "body": json.dumps({"processed": processed})}
