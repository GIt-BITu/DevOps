output "account1_db_account_id" {
  value = data.aws_caller_identity.db.account_id
}

output "account2_edge_account_id" {
  value = data.aws_caller_identity.edge.account_id
}

output "account3_core_account_id" {
  value = data.aws_caller_identity.core.account_id
}

output "db_host_private_ip" {
  value = aws_instance.db_host.private_ip
}

output "db_password" {
  value     = random_password.db_password.result
  sensitive = true
}

output "dynamodb_carts_arn" {
  value = aws_dynamodb_table.carts.arn
}

output "dynamodb_incidents_arn" {
  value = aws_dynamodb_table.incidents.arn
}

output "redis_endpoint" {
  value = "${aws_elasticache_cluster.redis.cache_nodes[0].address}:${aws_elasticache_cluster.redis.cache_nodes[0].port}"
}

output "edge_host_public_ip" {
  value = aws_instance.edge_host.public_ip
}

output "grafana_url" {
  value = "http://${aws_instance.edge_host.public_ip}:3000"
}

output "grafana_password" {
  value     = random_password.grafana_password.result
  sensitive = true
}

output "alb_url" {
  value = "http://${aws_lb.retail_ui.dns_name}"
}

output "eks_cluster_name" {
  value = aws_eks_cluster.shopops.name
}

output "ecr_ui_repository_url" {
  value = aws_ecr_repository.ui.repository_url
}

output "jenkins_public_ip" {
  value = aws_instance.jenkins.public_ip
}

output "jenkins_url" {
  value = "http://${aws_instance.jenkins.public_ip}:8080"
}

output "incidents_s3_bucket" {
  value = local.incidents_bucket_name
}

output "sns_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

output "incident_lambda_name" {
  value = aws_lambda_function.incident_handler.function_name
}

output "status_reporter_lambda_name" {
  value = aws_lambda_function.status_reporter.function_name
}

output "cloudwatch_alarm_name" {
  value = aws_cloudwatch_metric_alarm.high_cpu.alarm_name
}
