<div class="cover-page">
  <div class="cover-kicker">UNIVERSITY OF CONSTANTINE 2 • NTIC FACULTY • DEVOPS &amp; AWS CLOUD MODULE</div>
  <h1 class="cover-title">SHOPOPS</h1>
  <div class="cover-subtitle">Automated Multi-Account Deployment of a Cloud-Native E-Commerce Platform on Amazon EKS</div>
  <div class="cover-meta">
    <p><strong>Submitted by:</strong> Anes Abdelmalek • Nazim Lebiad • Anis Guergouris</p>
    <p><strong>Supervisor:</strong> Prof. Meriem Belguidoum</p>
    <p><strong>Repository:</strong> <a href="https://github.com/GIt-BITu/DevOps">https://github.com/GIt-BITu/DevOps</a></p>
    <p><strong>Reference Upstream:</strong> <a href="https://github.com/aws-containers/retail-store-sample-app">aws-containers/retail-store-sample-app</a></p>
    <p><strong>Date:</strong> December 11, 2026</p>
  </div>
</div>

<div class="blank-page"></div>

<div class="toc-page">

# Table of Contents

1. [Purpose, Objectives & Problem Statement](#1-purpose-objectives--problem-statement)
2. [Key Features & Capabilities](#2-key-features--capabilities)
3. [Upstream / Source Repository & ShopOps Adaptations](#3-upstream--source-repository--shopops-adaptations)
4. [Target Multi-Account Architecture](#4-target-multi-account-architecture)
5. [Complete Technology Stack](#5-complete-technology-stack)
6. [Infrastructure & Multi-Account AWS Topology](#6-infrastructure--multi-account-aws-topology)
7. [End-to-End Operational Flows](#7-end-to-end-operational-flows)
8. [Project Structure](#8-project-structure)
9. [Detailed Source Code, Configuration & Script Breakdown](#9-detailed-source-code-configuration--script-breakdown)
10. [Configurations, Environment Variables & Secrets Hygiene](#10-configurations-environment-variables--secrets-hygiene)
11. [Technical Choices & Trade-Offs Analysis](#11-technical-choices--trade-offs-analysis)
12. [Known Limitations & AWS Academy Constraints](#12-known-limitations--aws-academy-constraints)
13. [Implementation Steps & Commented Screenshots](#13-implementation-steps--commented-screenshots)
14. [How to Reproduce from Scratch](#14-how-to-reproduce-from-scratch)
15. [How to Contribute Code & Engineering Tips](#15-how-to-contribute-code--engineering-tips)
16. [FinOps Cost Governance & Blameless Post-Mortem Summary](#16-finops-cost-governance--blameless-post-mortem-summary)

</div>

---

## 1. Purpose, Objectives & Problem Statement

Modern cloud-native e-commerce platforms require rapid software delivery, strict security posture, elastic scaling under traffic spikes, deep observability, and strict cost governance (FinOps). Manual console-based cloud deployments are error-prone, non-reproducible, and frequently leave orphaned billable resources behind.

**ShopOps** solves these challenges by automating the entire lifecycle of a five-microservice e-commerce application across **three isolated AWS Academy Learner Lab accounts**:
- **Reproducible Multi-Account IaC:** Provision and destroy all networking, Kubernetes, CI/CD, database, caching, load balancing, and serverless resources with a single Terraform workflow.
- **Automated Secure CI/CD:** Trigger Docker builds, Trivy CVE vulnerability scans, Amazon ECR pushes, Amazon EKS rolling deployments, and email build notifications automatically on every `git push`.
- **Full-Stack Observability & Email Alerting:** Combine Kubernetes-native telemetry (Prometheus, Alertmanager, Grafana) with AWS-native monitoring (CloudWatch Alarms, EventBridge configuration/state rules, Python Lambdas, S3 archiving, and SNS email notifications to `anes.abdelmalek@univ-constantine2.dz`).
- **Resilience & FinOps:** Validate horizontal pod autoscaling (`2 → 5` replicas), zero-downtime rollbacks, `$10` billing budgets across all three accounts, and verified CLI teardown (`scripts/cleanup.sh`).

---

## 2. Key Features & Capabilities

| Capability | Implementation |
| :--- | :--- |
| **Multi-Account Cloud Isolation** | Clean separation across Account 1 (Terraform State & Databases), Account 2 (Redis, Grafana & ALB), and Account 3 (EKS, ECR, Jenkins, Prometheus & Serverless) connected via cross-account VPC Peering and DynamoDB Resource Policies. |
| **Polyglot 5-Microservice E-Commerce** | `ui` (Java Spring Boot), `catalog` (Go + MySQL 8.0), `carts` (Java Spring Boot + DynamoDB), `orders` (Java Spring Boot + PostgreSQL 16.1 + RabbitMQ 3), `checkout` (Node.js NestJS + ElastiCache Redis 7.1). |
| **Automated CI/CD with CVE Gating** | GitHub Push Webhook → Jenkins EC2 (`t3.small`) → Docker Multi-Stage Build → Trivy Scan (`HIGH,CRITICAL`) → Amazon ECR Push → `kubectl set image` + `rollout status` → SNS Email Report. |
| **Kubernetes Observability** | `kube-prometheus-stack` with `gp3` EBS persistent storage, `PrometheusRule` alerts (`ShopOpsPodCrashLooping`, `ShopOpsPodNotReady`), and cross-VPC Grafana dashboards. |
| **Serverless Audit & Email Alerts** | CloudWatch CPU Alarm (`> 75%`), EventBridge State/Config Change Rules, and hourly Status Reporter Lambda archive JSON reports in S3 + DynamoDB and email `anes.abdelmalek@univ-constantine2.dz`. |
| **Zero Static AWS Keys** | Exclusive reuse of AWS Academy `LabRole` and `LabInstanceProfile` via EC2 IMDS (`hop_limit = 2`), EKS Access Entries, and DynamoDB Resource-Based Policies. |

---

## 3. Upstream / Source Repository & ShopOps Adaptations

ShopOps is built on top of the official AWS Containers reference repository: **[`aws-containers/retail-store-sample-app`](https://github.com/aws-containers/retail-store-sample-app)** (v1.6.3).

### What the Upstream Repository Provides
- Complete source code (`src/{ui,catalog,cart,orders,checkout}`), Dockerfiles, and per-service Helm charts (`src/*/chart/`) plus an umbrella chart (`src/app/chart/`).
- Built-in Prometheus actuator/metrics annotations (`/actuator/prometheus`, `/metrics`), Spring Boot health probes (`/actuator/health/readiness`), and native AWS SDK v2 DynamoDB support in `src/cart/`.

### What ShopOps Added & Adapted
1. **Replaced Upstream Terraform (`terraform/`):** Upstream Terraform relies on `iam:CreateRole`, NAT Gateways (`$35/month`), and single-account `vpc` modules incompatible with AWS Academy Learner Lab. We replaced `terraform/` with a multi-account, NAT-free, `LabRole`-native IaC codebase spanning 3 accounts (`account1_db.tf`, `account2_edge.tf`, `account3_core.tf`, `jenkins.tf`, `monitoring_serverless.tf`).
2. **Cross-Account Persistence & Caching (`k8s/values-shopops.yaml`):** Wired `catalog` and `orders` to Account 1 MySQL/PostgreSQL, `carts` to Account 1 DynamoDB ARN (`idx_global_customerId` GSI + Resource Policy), and `checkout` to Account 2 ElastiCache Redis.
3. **CI/CD, Alerts & FinOps Tooling:** Added `Jenkinsfile`, `lambda/{incident_handler.py,status_reporter.py}`, `k8s/{hpa-ui.yaml,monitoring-values.yaml,prometheus-alert-rule.yaml,storageclass-gp3.yaml}`, and `scripts/{setup-kubeconfig.sh,deploy-k8s.sh,load-test.sh,cleanup.sh}`.

---

## 4. Target Multi-Account Architecture

![ShopOps Multi-Account Target Architecture](screenshots/00_architecture_diagram.png)

### Architectural Layer Summary
| Layer | Account | Components & Purpose |
| :--- | :--- | :--- |
| **State & Databases** | Account 1 (`430926890962` — Anes Abdelmalek) | VPC `10.1.0.0/16`, S3 TF State + DynamoDB Lock, DynamoDB (`shopops-carts`, `shopops-incidents` + Cross-Account Resource Policies), EC2 MySQL 8.0 + PostgreSQL 16.1. |
| **Edge & Visualization** | Account 2 (`501620529782` — Nazim Lebiad) | VPC `10.2.0.0/16`, Managed ElastiCache Redis 7.1 (`cache.t3.micro`), Application Load Balancer (`shopops-ui-alb`), Nginx Edge Proxy (`:8080`), Grafana Server (`:3000`). |
| **Core Compute, CI/CD & Serverless** | Account 3 (`329977820727` — Anis Guergouris) | VPC `10.3.0.0/16`, VPC Peering (`10.3 ↔ 10.1` & `10.3 ↔ 10.2`), Amazon EKS v1.33 (`2× t3.medium`, `aws-ebs-csi-driver` `gp3`), Amazon ECR (`retail-ui`), Jenkins EC2 (`t3.small`), 5 Microservices + RabbitMQ, Prometheus & Alertmanager, CloudWatch, EventBridge, Python Lambdas, SNS, S3 Archive. |

---

## 5. Complete Technology Stack

| Category | Tool / Service | Version / Spec | Role in ShopOps |
| :--- | :--- | :--- | :--- |
| **Cloud & IAM** | AWS Academy Learner Lab | 3 Accounts (`us-east-1`) | Isolated Data, Edge, and Core cloud environments using `LabRole` & `LabInstanceProfile`. |
| **Infrastructure as Code** | Terraform | `v1.9.8` (AWS Provider `~> 5.70`) | Multi-provider (`aws.db`, `aws.edge`, `aws.core`) automated provisioning & teardown. |
| **Container Orchestration** | Amazon EKS & Helm | EKS `v1.33`, Helm `v3.16.3` | Managed Kubernetes control plane, 2× `t3.medium` nodes, HPA, rolling updates. |
| **CI/CD & Security** | Jenkins LTS, Docker, Trivy | Jenkins `2.580.3`, Trivy `0.77.0`, Java 21 | Webhook-triggered pipeline: build, CVE scan, ECR push, EKS rollout, SNS notification. |
| **Container Registry** | Amazon ECR | `retail-ui` | Private AWS image registry with `scan_on_push = true`. |
| **Databases & Cache** | DynamoDB, MySQL, PostgreSQL, ElastiCache Redis, RabbitMQ | MySQL `8.0`, PG `16.1`, Redis `7.1`, RMQ `3` | Hybrid persistence: managed NoSQL + managed Redis + relational DBs + AMQP messaging. |
| **Observability** | Prometheus, Alertmanager, Grafana | `kube-prometheus-stack`, Grafana `11.4.0` | Cluster/Pod scraping (`gp3` PVC), custom `PrometheusRule` alerts, cross-VPC dashboards. |
| **Serverless & Events** | CloudWatch, EventBridge, SNS, AWS Lambda, S3 | Python `3.12` | Automated CPU alarms, config/state change tracking, hourly status snapshots, email alerts. |

---

## 6. Infrastructure & Multi-Account AWS Topology

### 6.1 Networking & Cross-Account VPC Peering
Each AWS account hosts an isolated `/16` VPC with two public subnets across `us-east-1a` and `us-east-1b` and an Internet Gateway (eliminating `$35/month` NAT Gateway charges per account):
- **VPC Peering (`core_to_db`):** Links Account 3 (`10.3.0.0/16`) ↔ Account 1 (`10.1.0.0/16`). Bidirectional routes allow EKS Pods (`catalog`, `orders`) to reach MySQL (`:3306`) and PostgreSQL (`:5432`) strictly over private AWS backbone IPs.
- **VPC Peering (`core_to_edge`):** Links Account 3 (`10.3.0.0/16`) ↔ Account 2 (`10.2.0.0/16`). Allows Account 2's ALB/Nginx proxy to reach EKS NodePort `:30080`, Account 2's Grafana to scrape Prometheus (`:30900`), and `checkout` Pods to reach ElastiCache Redis (`:6379`).

### 6.2 Security Groups & Cross-Account IAM
- **Zero Static Keys:** EKS worker nodes and Jenkins EC2 inherit `LabRole` (`LabInstanceProfile`). Account 3 EKS Access Entry (`AmazonEKSClusterAdminPolicy`) grants `LabRole` cluster-admin permissions for `kubectl` rollouts from Jenkins.
- **DynamoDB Cross-Account Resource Policies:** `aws_dynamodb_resource_policy` on `shopops-carts` (including `/index/*`) and `shopops-incidents` in Account 1 grants access strictly to `arn:aws:iam::329977820727:role/LabRole`.
- **Least-Privilege Ingress:** Jenkins port `8080` accepts only `allowed_cidr` and official GitHub Webhook IPv4 CIDRs; SSH (`22`) and Grafana (`3000`) accept only `allowed_cidr`; DB ports (`3306`, `5432`, `6379`) accept only `10.3.0.0/16`.

---

## 7. End-to-End Operational Flows

### 7.1 Customer E-Commerce Request Flow
1. User sends HTTP request to Account 2's public **Application Load Balancer** (`shopops-ui-alb:80`).
2. ALB forwards to Account 2's **Nginx Edge Proxy** (`:8080`), which routes across **VPC Peering (`10.2 ↔ 10.3`)** to Account 3's EKS worker nodes (`:30080` NodePort).
3. `ui` Pods in namespace `retail` call backend cluster services:
   - `catalog` queries **MySQL 8.0** (`10.1.x.x:3306` in Account 1).
   - `carts` calls **DynamoDB** `shopops-carts` (Account 1 ARN) using EC2 IMDS `LabRole` credentials (`hop_limit = 2`).
   - `orders` persists to **PostgreSQL 16.1** (`10.1.x.x:5432` in Account 1) and publishes async events to **RabbitMQ**.
   - `checkout` reads/writes session state in **ElastiCache Redis 7.1** (`cache.t3.micro` in Account 2).

### 7.2 CI/CD Pipeline Flow
1. Developer pushes code to `GIt-BITu/DevOps` (`master`).
2. GitHub Webhook dispatches `POST /github-webhook/` to Account 3 Jenkins EC2 (`:8080`).
3. Jenkins executes `Jenkinsfile`: `docker build` → `trivy image` scan → `aws ecr get-login-password` + `docker push` → `aws eks update-kubeconfig` + `kubectl set image` + `kubectl rollout status` → publishes formatted deployment report to SNS (`anes.abdelmalek@univ-constantine2.dz`).

### 7.3 Alarm, Status & Configuration Change Flow
1. **CloudWatch Alarm (`shopops-worker-high-cpu`):** Fires when worker ASG CPU exceeds `75%` → publishes to SNS `shopops-alerts`.
2. **EventBridge Rule (`shopops-state-config-changes`):** Captures EC2/EKS/ELB state or API configuration changes → invokes `incident_handler.py` Lambda → writes to Account 1 DynamoDB (`shopops-incidents`), archives JSON to Account 3 S3 (`shopops-incidents-329977820727`), and publishes formatted email to SNS (`anes.abdelmalek@univ-constantine2.dz`).
3. **Hourly / On-Demand Status Reporter:** EventBridge (`rate(1 hour)`) invokes `status_reporter.py` Lambda → collects EKS, EC2, and CloudWatch alarm states → archives JSON snapshot in S3 and emails summary via SNS.

---

## 8. Project Structure

```text
/home/alan/Desktop/DevOps/Project
├── CODE_OF_CONDUCT.md                 # Team & contributor code of conduct
├── CONTRIBUTING.md                    # PR & contribution workflow
├── Jenkinsfile                        # Declarative CI/CD pipeline + SNS report
├── README.md                          # Overview, runbook, edit guide & links
├── terraform/
│   ├── backend.tf                     # S3 + DynamoDB TF remote state (Account 1)
│   ├── versions.tf                    # 3 AWS provider aliases (db, edge, core)
│   ├── variables.tf                   # Profiles, CIDRs, alert_email, EKS v1.33
│   ├── main.tf                        # Shared data sources & SSH key pairs
│   ├── account1_db.tf                 # VPC 10.1, DynamoDB tables + policies, DB host
│   ├── account2_edge.tf               # VPC 10.2, ElastiCache Redis, Grafana/Proxy, ALB
│   ├── account3_core.tf               # VPC 10.3, VPC Peering, EKS v1.33, ECR
│   ├── jenkins.tf                     # Jenkins EC2 (t3.small) + restricted SG
│   ├── monitoring_serverless.tf       # S3, SNS email/lambda, CW alarm, EventBridge
│   ├── outputs.tf                     # Endpoints, ARNs, URLs, passwords (sensitive)
│   └── scripts/
│       ├── db_userdata.sh.tftpl       # Bootstraps MySQL 8.0 & PostgreSQL 16.1
│       ├── edge_userdata.sh.tftpl     # Bootstraps Nginx proxy & Grafana 11.4.0
│       └── jenkins_userdata.sh.tftpl  # Bootstraps Docker, Trivy, kubectl, Helm, Jenkins
├── lambda/
│   ├── incident_handler.py            # SNS + EventBridge -> DynamoDB + S3 + SNS Email
│   └── status_reporter.py             # Live EKS/EC2/Alarm status -> S3 + SNS Email
├── k8s/
│   ├── values-shopops.yaml            # 5 microservices cross-account Helm values
│   ├── hpa-ui.yaml                    # HPA (2..5 replicas @ 50% CPU)
│   ├── monitoring-values.yaml         # Prometheus & Alertmanager Helm values (gp3)
│   ├── prometheus-alert-rule.yaml     # ShopOpsPodCrashLooping & PodNotReady rules
│   └── storageclass-gp3.yaml          # EBS gp3 StorageClass for aws-ebs-csi-driver
├── scripts/
│   ├── setup-kubeconfig.sh            # Configures kubectl on operator & Jenkins EC2
│   ├── deploy-k8s.sh                  # Deploys retail + monitoring + syncs Account 2
│   ├── load-test.sh                   # Concurrent HTTP load generator for HPA test
│   └── cleanup.sh                     # Multi-account FinOps teardown + CLI verification
├── src/                               # Upstream Retail Store microservice code & charts
└── docs/                              # Documentation, report, PDF, post-mortem, video
```

---

## 9. Detailed Source Code, Configuration & Script Breakdown

### 9.1 Terraform Modules (`terraform/`)
- **`versions.tf` & `backend.tf`:** Configures Terraform `>= 1.9.0` with three named AWS providers (`aws.db`, `aws.edge`, `aws.core`) and stores state in Account 1's versioned S3 bucket (`shopops-tfstate-430926890962`) locked by `shopops-tfstate-lock`.
- **`account1_db.tf`:** Creates VPC `10.1.0.0/16`, `aws_instance.db_host` running Dockerized MySQL `8.0` and PostgreSQL `16.1`, plus `shopops-carts` (GSI `idx_global_customerId`) and `shopops-incidents` DynamoDB tables with `aws_dynamodb_resource_policy` authorizing Account 3's `LabRole`.
- **`account2_edge.tf`:** Creates VPC `10.2.0.0/16`, `aws_elasticache_cluster.redis` (`cache.t3.micro`), `aws_instance.edge_host` (Nginx reverse proxy `:8080` + Grafana `11.4.0` `:3000`), and `aws_lb.retail_ui` (Application Load Balancer `:80`).
- **`account3_core.tf`:** Creates VPC `10.3.0.0/16`, cross-account `aws_vpc_peering_connection` + accepters + bidirectional routes to both Account 1 and Account 2, `aws_ecr_repository.ui`, `aws_eks_cluster.shopops` (v1.33), `aws_eks_access_entry.lab_role` (`AmazonEKSClusterAdminPolicy`), `aws_eks_node_group.workers` (2× `t3.medium`), and `aws-ebs-csi-driver`.
- **`jenkins.tf` & `jenkins_userdata.sh.tftpl`:** Provisions `t3.small` Jenkins EC2 with a 2 GB swapfile, 2 GB `/tmp` `tmpfs`, EBS-backed `java.io.tmpdir`, Java 21, Docker, `kubectl`, `helm`, Trivy, Jenkins LTS, and Groovy auto-seeding for `shopops-ui-pipeline`.
- **`monitoring_serverless.tf`:** Provisions S3 archive bucket (`null_resource.incidents_bucket` using AWS CLI to avoid the AWS Academy SCP explicit deny on `s3:GetBucketObjectLockConfiguration`), SNS topic `shopops-alerts` with `email` subscription (`anes.abdelmalek@univ-constantine2.dz`), CloudWatch CPU Alarm (`> 75%`), EventBridge rules (`state_config_changes` and `hourly_status_report`), and both Python 3.12 Lambdas.

### 9.2 Serverless Python Functions (`lambda/`)
- **`lambda/incident_handler.py`:** Handles both SNS alarm payloads (`Records`) and direct EventBridge configuration/state change events (`detail-type`). Generates a UUID incident ID, writes summary fields to cross-account DynamoDB `shopops-incidents`, uploads the complete JSON document to S3 (`incidents/<YYYY-MM-DD>/<event_type>/<id>.json`), and emails EventBridge config changes via SNS.
- **`lambda/status_reporter.py`:** Queries `eks:DescribeCluster`, `ec2:DescribeInstances` (`Project=shopops`), and `cloudwatch:DescribeAlarms`, archives a JSON snapshot to `status-reports/<YYYY-MM-DD>/status-<HHMMSS>.json` in S3, and publishes a human-readable status email via SNS.

### 9.3 CI/CD Pipeline (`Jenkinsfile`)
Executes 5 main stages (`Resolve AWS Account & ECR`, `Build Docker Image`, `Trivy Security Scan` with EBS cache `--cache-dir /var/lib/jenkins/.cache/trivy`, `Push to Amazon ECR`, `Deploy to Amazon EKS` via `kubectl set image` + `kubectl rollout status`) and a `post` block publishing `SUCCESS`/`FAILURE` build reports to SNS before running `cleanWs()`.

### 9.4 Kubernetes Manifests (`k8s/`) & Scripts (`scripts/`)
- **`k8s/values-shopops.yaml`:** Disables in-cluster MySQL, PostgreSQL, DynamoDB, and Redis so all persistence/caching routes to Accounts 1 & 2, while exposing `ui` on `NodePort 30080`.
- **`k8s/hpa-ui.yaml` & `k8s/prometheus-alert-rule.yaml`:** Enforces `2–5` replica autoscaling on `ui` (`50%` CPU target) and defines `ShopOpsPodCrashLooping` & `ShopOpsPodNotReady`.
- **`scripts/deploy-k8s.sh`:** Injects runtime DB/Redis/DynamoDB endpoints from Terraform outputs via a temporary Helm values file (never stored in Git), deploys `retail` and `monitoring`, and updates Account 2's Nginx upstream and Grafana Prometheus datasource over SSH.
- **`scripts/cleanup.sh`:** Performs clean FinOps teardown across all 3 accounts (`kubectl delete svc`, `helm uninstall monitoring`, `kubectl delete pvc`, `terraform destroy -auto-approve`, and multi-account CLI verification).

---

## 10. Configurations, Environment Variables & Secrets Hygiene

- **Zero Secrets in Git:** AWS credentials remain strictly in `~/.aws/credentials` (`[shopops_db]`, `[shopops_edge]`, `[shopops_core]`). Runtime DB/Grafana passwords generated by `random_password` live only in Terraform remote state (`sensitive = true`) and are passed ephemerally via `/tmp` during `deploy-k8s.sh`.
- **Key Microservice Configuration Variables:**
  - `catalog`: `RETAIL_CATALOG_PERSISTENCE_PROVIDER=mysql`, `RETAIL_CATALOG_PERSISTENCE_ENDPOINT=<acct1-ip>:3306`
  - `orders`: `RETAIL_ORDERS_PERSISTENCE_PROVIDER=postgres`, `RETAIL_ORDERS_PERSISTENCE_ENDPOINT=<acct1-ip>:5432`, `RETAIL_ORDERS_MESSAGING_PROVIDER=rabbitmq`
  - `carts`: `RETAIL_CART_PERSISTENCE_PROVIDER=dynamodb`, `RETAIL_CART_PERSISTENCE_DYNAMODB_TABLE_NAME=arn:aws:dynamodb:us-east-1:430926890962:table/shopops-carts`
  - `checkout`: `RETAIL_CHECKOUT_PERSISTENCE_PROVIDER=redis`, `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL=redis://<acct2-elasticache>:6379`

---

## 11. Technical Choices & Trade-Offs Analysis

| Decision | Chosen Approach | Trade-Off & Justification |
| :--- | :--- | :--- |
| **Account 1 Relational DBs** | EC2 `t3.small` running MySQL 8.0 & PostgreSQL 16.1 | `rds:CreateDBInstance` is denied in Learner Lab; RDS Aurora takes ~15 min and costs `~$0.14+/hr`, whereas EC2 Docker DBs boot in `<45s` at `$0.02/hr` while demonstrating real VPC Peering connectivity. |
| **Account 2 ALB Routing** | ALB (`shopops-ui-alb`) → Account 2 Nginx Proxy → VPC Peering → EKS NodePort `30080` | AWS ELBv2 IP target groups do not natively target IPs in a peered VPC without Transit Gateway (blocked in Learner Lab). An in-VPC Nginx proxy on Account 2 (`t3.small`) keeps a genuine AWS ALB in Account 2 routing across VPC Peering cleanly. |
| **No NAT Gateways** | Public subnets + IGW + Security Groups | Saves `~$105/month` across 3 VPCs (`$35/VPC`) while maintaining strict port-level ingress rules. |
| **EKS Access Entries** | `API_AND_CONFIG_MAP` + `aws_eks_access_entry` for `LabRole` | Cleaner and less error-prone than manually patching `kube-system/aws-auth` ConfigMap so Jenkins (`LabInstanceProfile`) gets immediate `kubectl` permissions. |
| **S3 CLI Provisioner** | `null_resource.incidents_bucket` | Workaround for AWS Academy SCP explicit deny on `s3:GetBucketObjectLockConfiguration`, which causes Terraform's `aws_s3_bucket` resource refresh to fail with 403. |

---

## 12. Known Limitations & AWS Academy Constraints

1. **4-Hour Temporary STS Tokens:** AWS Academy Learner Lab session tokens expire after ~4 hours; refresh `~/.aws/credentials` profiles before running `terraform apply` or `destroy` in a new lab session.
2. **SNS Email Confirmation Requirement:** AWS SNS requires the recipient (`anes.abdelmalek@univ-constantine2.dz`) to click **Confirm subscription** in the initial confirmation email before alarm/status emails are delivered.
3. **VPC Peering & Non-Overlapping CIDRs:** All 3 VPCs must maintain distinct CIDRs (`10.1.0.0/16`, `10.2.0.0/16`, `10.3.0.0/16`) and remain in `us-east-1`.
4. **Dynamic EKS Node IPs:** If EKS scales worker nodes via ASG, run the Nginx/Grafana sync step in `scripts/deploy-k8s.sh` to refresh Account 2 upstream target IPs.

---

## 13. Implementation Steps & Commented Screenshots

*Live screenshots and terminal captures from the active 3-account AWS Learner Lab deployment are embedded below.*

### Step 1–2 — Multi-Account Terraform Provisioning & FinOps Budgets
Configured S3 remote state (`shopops-tfstate-430926890962`), DynamoDB lock (`shopops-tfstate-lock`), `$10` FinOps billing budgets in all 3 accounts, cross-account VPC Peering, DynamoDB Resource Policies, Account 1 MySQL/PostgreSQL, Account 2 ElastiCache Redis + ALB + Grafana, and Account 3 EKS v1.33 + ECR + Jenkins + Serverless stack.

### Step 3 — Retail Storefront, Account 2 ALB & Cross-Account DynamoDB
![Retail Store Home via Account 2 ALB](screenshots/01_retail_store_home.png)
*Figure 1: Live Retail Store storefront served via Account 2 Application Load Balancer (`shopops-ui-alb`) over VPC Peering to Account 3 EKS `ui` Pods.*

![Retail Store Cart in Account 1 DynamoDB](screenshots/02_retail_store_cart.png)
*Figure 2: Shopping cart item (`Aqua Ace GT`, `$10000`) persisted cross-account into Account 1 DynamoDB (`shopops-carts`) via `LabRole` and `aws_dynamodb_resource_policy`.*

### Step 4 — Jenkins CI/CD Pipeline, Trivy Scan & ECR Rollout
![Jenkins Pipeline Overview](screenshots/06_jenkins_pipeline.png)
*Figure 3: Jenkins `shopops-ui-pipeline` dashboard triggered via GitHub Webhook.*

![Jenkins Build Console](screenshots/07_jenkins_build3_console.png)
*Figure 4: Jenkins console confirming GitHub push webhook trigger and multi-stage build.*

![Jenkins Rollout Success](screenshots/07b_jenkins_build3_deploy_success.png)
*Figure 5: Successful Kubernetes rolling deployment verification and SNS email notification dispatch.*

### Step 5 — Prometheus Alerting & Account 2 Grafana Dashboards
![Prometheus CrashLoopBackOff Alert Firing](screenshots/03_prometheus_alerts_firing.png)
*Figure 6: Prometheus `/alerts` showing `ShopOpsPodCrashLooping` actively `FIRING` in namespace `retail`.*

![Grafana Namespace Pods Dashboard](screenshots/04_grafana_k8s_pods.png)
*Figure 7: Grafana `Kubernetes / Compute Resources / Namespace (Pods)` scraping Account 3 Prometheus over VPC Peering.*

![Grafana Cluster Overview Dashboard](screenshots/05_grafana_cluster_overview.png)
*Figure 8: Cluster-wide CPU and memory telemetry across `retail`, `monitoring`, and `kube-system`.*

### Step 6 — CloudWatch, EventBridge, SNS Email & Serverless Audit
![Serverless CloudWatch, EventBridge, DynamoDB & S3 Evidence](screenshots/09_serverless_dynamodb_s3.png)
*Figure 9: Verification of CloudWatch alarm & EventBridge status/config events persisted to Account 1 DynamoDB (`shopops-incidents`), archived to Account 3 S3, and emailed via SNS.*

### Step 7 — HPA Autoscaling, Rollback & Multi-Account FinOps Teardown
![HPA Scaling and Rolling Rollback](screenshots/08_hpa_and_rollback.png)
*Figure 10: HPA scaling `ui` up to `5` replicas under HTTP load (`467%/50%` CPU) alongside `kubectl rollout undo` verification.*

![FinOps Cleanup Verified](screenshots/10_finops_cleanup_verified.png)
*Figure 11: Multi-account `scripts/cleanup.sh` execution and AWS CLI verification confirming zero remaining billable instances or clusters.*

---

## 14. How to Reproduce from Scratch

1. **Configure 3 AWS CLI Profiles (`~/.aws/credentials`):** Add `[shopops_db]`, `[shopops_edge]`, and `[shopops_core]` Learner Lab credentials with `region = us-east-1`.
2. **Bootstrap Account 1 Remote State & `$10` Budgets:** Create `shopops-tfstate-<acct1>` S3 bucket and `shopops-tfstate-lock` DynamoDB table in `shopops_db`.
3. **Provision Infrastructure:**
   ```bash
   cd terraform && terraform init && terraform apply -auto-approve
   ```
4. **Confirm SNS Email:** Click **Confirm subscription** in the AWS Notification email sent to `anes.abdelmalek@univ-constantine2.dz`.
5. **Deploy Kubernetes & Wire Accounts:**
   ```bash
   cd .. && ./scripts/setup-kubeconfig.sh && ./scripts/deploy-k8s.sh
   ```
6. **Configure GitHub Webhook:** Point repository webhook (`push` events, `application/json`) to `http://<jenkins_public_ip>:8080/github-webhook/`.
7. **Validate & Clean Up:** Run `./scripts/load-test.sh`, invoke `shopops-status-reporter` Lambda, test `crashloop-test` alert, and execute `./scripts/cleanup.sh` before ending the lab session.

---

## 15. How to Contribute Code & Engineering Tips

- Read [`CODE_OF_CONDUCT.md`](../CODE_OF_CONDUCT.md) and [`CONTRIBUTING.md`](../CONTRIBUTING.md) before submitting changes.
- **Branching & Testing:** Branch from `master`, run `terraform fmt -check && terraform validate` for IaC changes, and `helm lint src/app/chart` for Kubernetes chart edits.
- **Learner Lab Best Practices:**
  - Always set `http_put_response_hop_limit = 2` on EC2 instances hosting containers so pods can reach IMDSv2.
  - Keep `TMPDIR` and Trivy's `--cache-dir` on the 30 GB EBS root volume (`/var/lib/jenkins/...`) because AL2023 mounts `/tmp` as a small RAM-backed `tmpfs`.
  - Never hardcode AWS keys, passwords, or private `.pem` keys in commits—always reference `LabRole`, `random_password`, and `~/.ssh/`.

---

## 16. FinOps Cost Governance & Blameless Post-Mortem Summary

- **FinOps Cost Control:** Eliminating NAT Gateways (`-$105/month`), using `t3.small`/`t3.medium` compute, `cache.t3.micro` Redis, `PAY_PER_REQUEST` DynamoDB, `$10` budgets across all 3 accounts, and executing `scripts/cleanup.sh` at session close keeps total multi-account lab spend under **~$2–$5 per test cycle**.
- **Blameless Post-Mortem:** Detailed root-cause analyses of `/tmp` `tmpfs` exhaustion, Grafana memory tuning, S3 ObjectLock SCP restrictions, and controlled chaos tests are documented in [`docs/post-mortem.md`](post-mortem.md).
