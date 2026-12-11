# ShopOps — Multi-Account DevOps & AWS EKS E-Commerce Platform

**University of Constantine 2 • NTIC Faculty • DevOps & AWS Cloud Module**  
**Team:** Anes Abdelmalek • Nazim Lebiad • Anis Guergouris  
**Upstream Reference:** [`aws-containers/retail-store-sample-app`](https://github.com/aws-containers/retail-store-sample-app)

---

## 1. Project Overview

**ShopOps** automates the end-to-end provisioning, CI/CD delivery, vulnerability scanning, Kubernetes orchestration, observability, autoscaling, serverless incident remediation, email reporting, and FinOps teardown of a 5-microservice e-commerce platform across **three isolated AWS Academy Learner Lab accounts** connected via cross-account **VPC Peering** and **DynamoDB Resource-Based Policies**:

| AWS Account | Owner | Responsibilities |
| :--- | :--- | :--- |
| **Account 1 (`430926890962` — `shopops_db`)** | Anes Abdelmalek | Terraform Remote State (S3 + DynamoDB Lock), DynamoDB (`shopops-carts`, `shopops-incidents`), MySQL 8.0 (`catalog`), PostgreSQL 16.1 (`orders`) |
| **Account 2 (`501620529782` — `shopops_edge`)** | Nazim Lebiad | Managed ElastiCache Redis (`checkout`), Grafana Observability Server, Public AWS Application Load Balancer (`ui`) & Reverse Proxy |
| **Account 3 (`329977820727` — `shopops_core`)** | Anis Guergouris | Amazon EKS v1.30 (`eks-shopops`), Amazon ECR (`retail-ui`), Jenkins CI/CD (`t3.small` + Trivy), 5 Retail Microservices + RabbitMQ, Prometheus & Alertmanager, CloudWatch, EventBridge, SNS Email (`anes.abdelmalek@univ-constantine2.dz`), Python Lambdas, S3 Archive |

![ShopOps Target Architecture](docs/screenshots/00_architecture_diagram.png)

---

## 2. What Is Inside This Repository

```text
.
├── CODE_OF_CONDUCT.md               # Community & team collaboration standards
├── CONTRIBUTING.md                  # Contribution guidelines
├── Jenkinsfile                      # Declarative CI/CD: Build -> Trivy -> ECR -> EKS Rollout -> SNS Email
├── terraform/                       # Multi-account IaC (providers: aws.db, aws.edge, aws.core)
│   ├── backend.tf                   # S3 + DynamoDB remote state in Account 1 (shopops_db)
│   ├── versions.tf                  # Terraform >= 1.9, 3 AWS provider aliases
│   ├── variables.tf                 # Profiles, CIDRs, alert_email, EKS version
│   ├── main.tf                      # Shared data sources & EC2 SSH key pairs across all 3 accounts
│   ├── account1_db.tf               # VPC 10.1.0.0/16, DynamoDB tables + policies, MySQL/PostgreSQL host
│   ├── account2_edge.tf             # VPC 10.2.0.0/16, ElastiCache Redis, Grafana/Proxy EC2, ALB
│   ├── account3_core.tf             # VPC 10.3.0.0/16, VPC Peering, EKS v1.30 + EBS CSI, ECR
│   ├── jenkins.tf                   # Jenkins EC2 (t3.small + LabInstanceProfile + restricted SG)
│   ├── monitoring_serverless.tf     # S3 archive, SNS email/lambda, CloudWatch CPU alarm, EventBridge rules
│   ├── outputs.tf                   # Endpoints, ARNs, ALB URL, Grafana URL, Jenkins URL
│   └── scripts/*.tftpl              # EC2 cloud-init bootstrap scripts
├── lambda/
│   ├── incident_handler.py          # Processes SNS alarms & EventBridge config changes -> DDB + S3 + Email
│   └── status_reporter.py           # Collects live EKS/EC2/CloudWatch status -> S3 + SNS Email report
├── k8s/
│   ├── values-shopops.yaml          # 5 microservices wired across Account 1 DBs & Account 2 Redis
│   ├── hpa-ui.yaml                  # HorizontalPodAutoscaler (2..5 replicas @ 50% CPU)
│   ├── monitoring-values.yaml       # Prometheus & Alertmanager Helm values (gp3 EBS storage)
│   ├── prometheus-alert-rule.yaml   # PrometheusRule alerts (ShopOpsPodCrashLooping, ShopOpsPodNotReady)
│   └── storageclass-gp3.yaml        # EBS gp3 StorageClass for EKS aws-ebs-csi-driver
├── scripts/
│   ├── setup-kubeconfig.sh          # Configures kubectl on operator & Jenkins EC2
│   ├── deploy-k8s.sh                # Deploys Helm workloads, Prometheus, HPA, and wires Account 2 Edge/ALB
│   ├── load-test.sh                 # HTTP load test validating HPA scaling (2 -> 5 replicas)
│   └── cleanup.sh                   # Mandatory FinOps teardown + CLI verification across all 3 accounts
├── src/                             # Upstream Retail Store microservice sources & Helm charts
└── docs/                            # Full project documentation, report, PDF, post-mortem & demo video
```

---

## 3. How to Run

### Prerequisites
- AWS CLI v2 with 3 Learner Lab profiles configured in `~/.aws/credentials`: `[shopops_db]`, `[shopops_edge]`, and `[shopops_core]`.
- `terraform` (`>= 1.9.0`), `kubectl`, `helm` (`v3`), and an SSH key pair at `~/.ssh/shopops-key`.
- Confirm the SNS subscription email sent to `anes.abdelmalek@univ-constantine2.dz` once Terraform provisions the SNS topic.

### Step-by-Step Deployment
```bash
# 1. Provision multi-account AWS infrastructure (VPCs, Peering, EKS, ECR, DBs, Redis, ALB, Jenkins, Serverless)
cd terraform
terraform init
terraform apply -auto-approve

# 2. Configure kubectl locally and on Jenkins EC2
cd ..
./scripts/setup-kubeconfig.sh

# 3. Deploy the 5 microservices, Prometheus, Alertmanager, HPA, and sync Account 2 ALB & Grafana
./scripts/deploy-k8s.sh

# 4. Validate HPA autoscaling & serverless status reporting
./scripts/load-test.sh "$(cd terraform && terraform output -raw alb_url)" 60
aws lambda invoke --profile shopops_core --region us-east-1 \
  --function-name shopops-status-reporter /tmp/status.json && cat /tmp/status.json

# 5. Mandatory FinOps Teardown when finished
./scripts/cleanup.sh
```

---

## 4. How to Edit & Customize

- **Change Alert Email or Allowed Operator IP:** Edit `alert_email` or `allowed_cidr` in [`terraform/variables.tf`](terraform/variables.tf) (or pass `-var="allowed_cidr=YOUR_IP/32"`).
- **Modify Microservice Behavior or UI:** Edit source files under [`src/ui/`](src/ui) (or other services under [`src/`](src/)) and push to `master`; the GitHub Webhook automatically triggers [`Jenkinsfile`](Jenkinsfile) to build, scan with Trivy, push to ECR, roll out to EKS, and email a deployment report.
- **Adjust Kubernetes Scaling or Alerts:** Edit [`k8s/hpa-ui.yaml`](k8s/hpa-ui.yaml) or [`k8s/prometheus-alert-rule.yaml`](k8s/prometheus-alert-rule.yaml) and run `kubectl apply -f k8s/...`.
- **Extend Serverless Reports:** Update [`lambda/incident_handler.py`](lambda/incident_handler.py) or [`lambda/status_reporter.py`](lambda/status_reporter.py) and re-run `terraform apply`.

---

## 5. Documentation & Code of Conduct

- **Full Documentation Index:** See [`docs/`](docs/) — including [Architecture](docs/architecture.md), [Infrastructure](docs/infrastructure.md), [CI/CD Pipeline](docs/cicd-pipeline.md), [Observability & Serverless](docs/observability-serverless.md), [Operations Runbook](docs/operations-runbook.md), [Post-Mortem](docs/post-mortem.md), and the full [ShopOps Technical Report (PDF)](docs/ShopOps_Report.pdf).
- **Community & Collaboration Standards:** All contributors and team members must follow our [**Code of Conduct**](CODE_OF_CONDUCT.md) and [**Contributing Guide**](CONTRIBUTING.md).
