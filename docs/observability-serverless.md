# ShopOps Observability, Alarms & Serverless Reporting

## 1. Kubernetes Monitoring (`kube-prometheus-stack`)
- **Prometheus & Alertmanager (Account 3 EKS):** Installed in namespace `monitoring` with persistent `10Gi` `gp3` EBS storage (`aws-ebs-csi-driver`) and `NodePort 30900` / `30903`.
- **Grafana Server (Account 2 `shopops_edge`):** Runs containerized Grafana `11.4.0` on `:3000`, pre-provisioned to scrape Account 3 Prometheus (`http://<eks-worker-ip>:30900`) over VPC Peering (`10.2.0.0/16 ↔ 10.3.0.0/16`).
- **Custom Alert Rules (`k8s/prometheus-alert-rule.yaml`):**
  - `ShopOpsPodCrashLooping`: Fires (`severity: critical`) when `rate(kube_pod_container_status_restarts_total{namespace="retail"}[5m]) > 0` for `30s`.
  - `ShopOpsPodNotReady`: Fires (`severity: warning`) when `kube_pod_status_ready{namespace="retail", condition="true"} == 0` for `1m`.

## 2. CloudWatch, EventBridge, SNS Email & Python Lambdas
- **Email Delivery (`anes.abdelmalek@univ-constantine2.dz`):** Subscribed to SNS topic `shopops-alerts` (`aws_sns_topic_subscription.email_alerts`).
- **CloudWatch CPU Alarm (`shopops-worker-high-cpu`):** Evaluates `AWS/EC2` `CPUUtilization > 75%` (`period = 60s`) on the EKS worker Auto Scaling Group; triggers SNS email + `shopops-incident-handler` Lambda.
- **EventBridge Configuration & State Change Rule (`shopops-state-config-changes`):** Captures `aws.ec2`, `aws.eks`, and `aws.elasticloadbalancing` state changes and CloudTrail configuration API calls, invoking `incident_handler.py` to log to Account 1 DynamoDB (`shopops-incidents`), archive JSON to Account 3 S3 (`shopops-incidents-329977820727`), and email a formatted configuration change report via SNS.
- **Status Reporter (`shopops-status-reporter`):** Triggered hourly by EventBridge (`rate(1 hour)`) or on demand; inspects EKS cluster state, EC2 instances, and CloudWatch alarms, archives JSON in S3, and emails a full status summary via SNS.
