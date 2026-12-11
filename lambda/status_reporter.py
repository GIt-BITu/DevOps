"""
ShopOps Periodic & On-Demand Status Reporter Lambda
Collects live infrastructure status (EKS cluster, EC2 instances, CloudWatch alarms)
in Account 3, archives a JSON status snapshot to S3, and emails a summary report
via Amazon SNS to `anes.abdelmalek@univ-constantine2.dz`.
"""

import json
import os
from datetime import datetime, timezone
import boto3

eks = boto3.client("eks")
ec2 = boto3.client("ec2")
cw = boto3.client("cloudwatch")
s3 = boto3.client("s3")
sns = boto3.client("sns")

CLUSTER_NAME = os.environ.get("CLUSTER_NAME", "eks-shopops")
ARCHIVE_BUCKET = os.environ["ARCHIVE_BUCKET"]
SNS_TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]


def lambda_handler(event, context):
    now = datetime.now(timezone.utc)
    ts = now.isoformat()

    # 1. EKS Cluster Status
    eks_summary = {}
    try:
        c = eks.describe_cluster(name=CLUSTER_NAME)["cluster"]
        eks_summary = {
            "name": c["name"],
            "status": c["status"],
            "version": c["version"],
            "endpoint": c.get("endpoint", ""),
        }
    except Exception as exc:
        eks_summary = {"error": str(exc)}

    # 2. EC2 Instances Tagged Project=shopops
    instances = []
    res = ec2.describe_instances(Filters=[{"Name": "tag:Project", "Values": ["shopops"]}])
    for r in res.get("Reservations", []):
        for inst in r.get("Instances", []):
            name_tag = next((t["Value"] for t in inst.get("Tags", []) if t["Key"] == "Name"), "")
            instances.append({
                "id": inst["InstanceId"],
                "name": name_tag,
                "type": inst["InstanceType"],
                "state": inst["State"]["Name"],
                "private_ip": inst.get("PrivateIpAddress", ""),
            })

    # 3. CloudWatch Alarms
    alarms = [
        {"name": a["AlarmName"], "state": a["StateValue"], "reason": a.get("StateReason", "")}
        for a in cw.describe_alarms(AlarmNamePrefix="shopops")["MetricAlarms"]
    ]

    report = {
        "timestamp": ts,
        "eks_cluster": eks_summary,
        "ec2_instances": instances,
        "cloudwatch_alarms": alarms,
    }

    s3_key = f"status-reports/{ts[:10]}/status-{now.strftime('%H%M%S')}.json"
    s3.put_object(
        Bucket=ARCHIVE_BUCKET,
        Key=s3_key,
        Body=json.dumps(report, indent=2),
        ContentType="application/json",
    )

    lines = [
        "ShopOps Automated Status Report",
        "================================",
        f"Timestamp     : {ts}",
        f"EKS Cluster   : {eks_summary.get('name', CLUSTER_NAME)} ({eks_summary.get('status', 'N/A')}, k8s {eks_summary.get('version', 'N/A')})",
        f"S3 Snapshot   : s3://{ARCHIVE_BUCKET}/{s3_key}",
        "",
        "EC2 Instances:",
    ]
    for i in instances:
        lines.append(f"  - {i['name']} ({i['id']}): {i['state']} | {i['type']} | {i['private_ip']}")
    lines.append("")
    lines.append("CloudWatch Alarms:")
    for a in alarms:
        lines.append(f"  - {a['name']}: {a['state']}")

    sns.publish(
        TopicArn=SNS_TOPIC_ARN,
        Subject=f"[ShopOps Status Report] EKS={eks_summary.get('status', 'N/A')} ({ts[:16]}Z)"[:100],
        Message="\n".join(lines),
    )

    return {"statusCode": 200, "body": json.dumps({"s3_key": s3_key, "report": report})}
