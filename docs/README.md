# ShopOps Documentation Index

Welcome to the complete technical documentation for **ShopOps**:

1. [**Architecture Overview**](architecture.md) — 3-Account AWS topology, VPC Peering, DynamoDB Resource Policies, and end-to-end request/event flows.
2. [**Infrastructure as Code (Terraform)**](infrastructure.md) — Multi-provider backend, VPCs, EKS v1.33, ElastiCache Redis, ALB, EC2 databases, and security hardening.
3. [**CI/CD Pipeline**](cicd-pipeline.md) — GitHub Webhook automation, Jenkins EC2, Trivy CVE scanning, ECR, EKS rollout, and SNS email notifications.
4. [**Observability & Serverless Reporting**](observability-serverless.md) — Prometheus, Alertmanager, Account 2 Grafana, CloudWatch alarms, EventBridge config change rules, Python Lambdas, and S3 archiving.
5. [**Operations Runbook & Contributing Tips**](operations-runbook.md) — Day-2 commands, load testing, rollback, FinOps teardown, and contributor workflow.
6. [**Blameless Post-Mortem**](post-mortem.md) — Root cause analysis and mitigations from deployment validation.
7. [**Full Technical Report (Markdown)**](ShopOps_Report.md) | [**Compiled PDF**](ShopOps_Report.pdf)
8. [**Narrated Demo Video**](ShopOps_Demo.mp4)
