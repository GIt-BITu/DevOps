# terraform/monitoring_serverless.tf — Account 3 (329977820727)
# S3 Archive + SNS (Email + Lambda) + CloudWatch Alarms + EventBridge Status & Config Change Reports

locals {
  incidents_bucket_name = "${var.project_name}-incidents-${data.aws_caller_identity.core.account_id}"
}

# Managed via AWS CLI provisioner to avoid AWS Academy SCP explicit deny on s3:GetBucketObjectLockConfiguration
resource "null_resource" "incidents_bucket" {
  triggers = {
    bucket_name = local.incidents_bucket_name
    region      = var.aws_region
    profile     = var.core_profile
  }

  provisioner "local-exec" {
    command = <<-EOT
      aws s3api head-bucket --profile ${self.triggers.profile} --bucket ${self.triggers.bucket_name} 2>/dev/null || \
        aws s3api create-bucket --profile ${self.triggers.profile} --bucket ${self.triggers.bucket_name} --region ${self.triggers.region}
      aws s3api put-public-access-block --profile ${self.triggers.profile} --bucket ${self.triggers.bucket_name} \
        --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
    EOT
  }

  provisioner "local-exec" {
    when    = destroy
    command = "aws s3 rb --profile ${self.triggers.profile} s3://${self.triggers.bucket_name} --force || true"
  }
}

resource "aws_sns_topic" "alerts" {
  provider = aws.core
  name     = "${var.project_name}-alerts"
}

# Email subscription for CloudWatch Alarms, Status Reports, and Configuration Changes
resource "aws_sns_topic_subscription" "email_alerts" {
  provider  = aws.core
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Allow EventBridge to publish directly to SNS if needed
resource "aws_sns_topic_policy" "alerts" {
  provider = aws.core
  arn      = aws_sns_topic.alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudWatchAndEventBridgePublish"
        Effect    = "Allow"
        Principal = { Service = ["cloudwatch.amazonaws.com", "events.amazonaws.com"] }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.alerts.arn
      }
    ]
  })
}

# 1. Incident & Config Change Handler Lambda (writes to Account 1 DynamoDB + Account 3 S3 + SNS)
data "archive_file" "incident_lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/incident_handler.py"
  output_path = "${path.module}/.build/incident_handler.zip"
}

resource "aws_lambda_function" "incident_handler" {
  provider         = aws.core
  function_name    = "${var.project_name}-incident-handler"
  role             = data.aws_iam_role.core_lab_role.arn
  handler          = "incident_handler.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  filename         = data.archive_file.incident_lambda_zip.output_path
  source_code_hash = data.archive_file.incident_lambda_zip.output_base64sha256

  environment {
    variables = {
      INCIDENTS_TABLE = aws_dynamodb_table.incidents.arn
      ARCHIVE_BUCKET  = local.incidents_bucket_name
      SNS_TOPIC_ARN   = aws_sns_topic.alerts.arn
    }
  }

  depends_on = [null_resource.incidents_bucket]
}

resource "aws_lambda_permission" "allow_sns" {
  provider      = aws.core
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.incident_handler.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.alerts.arn
}

resource "aws_sns_topic_subscription" "incident_lambda" {
  provider  = aws.core
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.incident_handler.arn
}

# 2. CloudWatch Worker CPU > 75% Alarm
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  provider            = aws.core
  alarm_name          = "${var.project_name}-worker-high-cpu"
  alarm_description   = "Triggers when ShopOps EKS worker ASG CPUUtilization exceeds 75%"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 75
  treat_missing_data  = "notBreaching"

  dimensions = {
    AutoScalingGroupName = aws_eks_node_group.workers.resources[0].autoscaling_groups[0].name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

# 3. EventBridge Rule — State & Configuration Changes (EC2, EKS, CloudTrail API Calls)
resource "aws_cloudwatch_event_rule" "state_config_changes" {
  provider    = aws.core
  name        = "${var.project_name}-state-config-changes"
  description = "Captures EC2 state changes, EKS events, and infrastructure configuration API changes"

  event_pattern = jsonencode({
    source = ["aws.ec2", "aws.eks", "aws.elasticloadbalancing"]
    detail-type = [
      "EC2 Instance State-change Notification",
      "EKS Cluster State Change",
      "EKS Nodegroup State Change",
      "AWS API Call via CloudTrail"
    ]
  })
}

resource "aws_cloudwatch_event_target" "config_change_lambda" {
  provider  = aws.core
  rule      = aws_cloudwatch_event_rule.state_config_changes.name
  target_id = "ShopOpsIncidentHandler"
  arn       = aws_lambda_function.incident_handler.arn
}

resource "aws_lambda_permission" "allow_eventbridge_config" {
  provider      = aws.core
  statement_id  = "AllowExecutionFromEventBridgeConfig"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.incident_handler.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.state_config_changes.arn
}

# 4. Periodic & On-Demand Status Reporter Lambda + Hourly EventBridge Schedule
data "archive_file" "status_reporter_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/status_reporter.py"
  output_path = "${path.module}/.build/status_reporter.zip"
}

resource "aws_lambda_function" "status_reporter" {
  provider         = aws.core
  function_name    = "${var.project_name}-status-reporter"
  role             = data.aws_iam_role.core_lab_role.arn
  handler          = "status_reporter.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  filename         = data.archive_file.status_reporter_zip.output_path
  source_code_hash = data.archive_file.status_reporter_zip.output_base64sha256

  environment {
    variables = {
      CLUSTER_NAME   = aws_eks_cluster.shopops.name
      ARCHIVE_BUCKET = local.incidents_bucket_name
      SNS_TOPIC_ARN  = aws_sns_topic.alerts.arn
    }
  }

  depends_on = [null_resource.incidents_bucket]
}

resource "aws_cloudwatch_event_rule" "hourly_status_report" {
  provider            = aws.core
  name                = "${var.project_name}-hourly-status-report"
  description         = "Generates hourly ShopOps system status report to S3 and SNS email"
  schedule_expression = "rate(1 hour)"
}

resource "aws_cloudwatch_event_target" "status_reporter_target" {
  provider  = aws.core
  rule      = aws_cloudwatch_event_rule.hourly_status_report.name
  target_id = "ShopOpsStatusReporter"
  arn       = aws_lambda_function.status_reporter.arn
}

resource "aws_lambda_permission" "allow_eventbridge_status" {
  provider      = aws.core
  statement_id  = "AllowExecutionFromEventBridgeStatus"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.status_reporter.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.hourly_status_report.arn
}
