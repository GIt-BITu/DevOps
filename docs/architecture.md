# ShopOps Architecture Documentation

## 1. Multi-Account Cloud Topology

ShopOps separates infrastructure concerns across **three AWS Academy Learner Lab accounts** in `us-east-1`, matching real-world enterprise landing-zone isolation (Data/State Account, Edge/Presentation Account, and Core Compute/CI-CD Account) while staying within each student account's `$50` credit budget:

1. **Account 1 — Terraform State & Databases (`430926890962`, `shopops_db`):**
   - **VPC:** `10.1.0.0/16` (2 public subnets `us-east-1a` & `us-east-1b`).
   - **Terraform Remote State:** S3 bucket `shopops-tfstate-430926890962` (versioned, encrypted) + DynamoDB lock table `shopops-tfstate-lock`.
   - **NoSQL Managed Tables:** `shopops-carts` (partition key `id`, GSI `idx_global_customerId`, `PAY_PER_REQUEST`) and `shopops-incidents` (`id`, `PAY_PER_REQUEST`). Both expose AWS **DynamoDB Resource-Based Policies** granting Account 3's `LabRole` least-privilege data operations without static IAM keys.
   - **Relational Databases (`db_host` EC2 `t3.small`):** Runs containerized **MySQL 8.0** (`:3306`, `catalog`) and **PostgreSQL 16.1** (`:5432`, `orders`) with `gp3` storage, reachable strictly from `10.3.0.0/16` via VPC Peering.

2. **Account 2 — Edge, Caching & Visualization (`501620529782`, `shopops_edge`):**
   - **VPC:** `10.2.0.0/16` (2 public subnets `us-east-1a` & `us-east-1b`).
   - **Managed Cache:** Amazon ElastiCache **Redis 7.1** (`cache.t3.micro`, `:6379`) in a multi-AZ subnet group, open strictly to `10.3.0.0/16` via VPC Peering.
   - **Application Load Balancer (`shopops-ui-alb`):** Internet-facing ALB on `:80` health-checking `/actuator/health/readiness` and forwarding traffic through Account 2's Nginx edge reverse proxy (`:8080`) over VPC Peering to Account 3 EKS worker nodes (`:30080`).
   - **Grafana Server:** Containerized Grafana `11.4.0` (`:3000`) querying Prometheus in Account 3 (`http://<eks-worker-ip>:30900`) across VPC Peering.

3. **Account 3 — Core Compute, CI/CD & Serverless (`329977820727`, `shopops_core`):**
   - **VPC:** `10.3.0.0/16` (2 public subnets tagged with `kubernetes.io/role/elb = 1`).
   - **Kubernetes:** Amazon **EKS v1.30** (`eks-shopops`) with 2 `t3.medium` managed worker nodes (`LabRole`), `aws-ebs-csi-driver`, and `gp3` `StorageClass`.
   - **CI/CD:** Amazon **ECR** (`retail-ui`) + **Jenkins EC2** (`t3.small`, `LabInstanceProfile`) triggered by GitHub Webhooks, running Docker builds, Trivy vulnerability scans, ECR pushes, EKS rollouts (`AWS EKS Access Entry`), and SNS build emails.
   - **Observability & Serverless:** Prometheus + Alertmanager (`kube-prometheus-stack` with `gp3` PVCs), CloudWatch Worker CPU Alarm (`> 75%`), EventBridge State/Config Change & Hourly Status Rules, Python Lambdas (`incident_handler`, `status_reporter`), S3 Archive (`shopops-incidents-329977820727`), and Amazon **SNS** (`shopops-alerts` → `anes.abdelmalek@univ-constantine2.dz`).

## 2. End-to-End Request & Event Flows

- **Customer Request Flow:** User → Account 2 ALB (`:80`) → Account 2 Nginx Proxy (`:8080`) → VPC Peering (`10.2.0.0/16 ↔ 10.3.0.0/16`) → Account 3 EKS NodePort (`:30080`) → `ui` Pods → `catalog` (Account 1 MySQL via peering), `carts` (Account 1 DynamoDB via Resource Policy), `orders` (Account 1 PostgreSQL + RabbitMQ), `checkout` (Account 2 ElastiCache Redis via peering).
- **CI/CD Flow:** Developer `git push` → GitHub Webhook → Account 3 Jenkins EC2 → `docker build` → `trivy image` → `docker push` to ECR → `kubectl set image` + `rollout status` on EKS → SNS Email Notification to `anes.abdelmalek@univ-constantine2.dz`.
- **Alarm & Config Change Flow:** CloudWatch Alarm (`CPU > 75%`) OR EventBridge (`EC2/EKS/ELB state or API config change`) → SNS Topic / Lambda → DynamoDB `shopops-incidents` (Account 1) + S3 JSON Archive (Account 3) + Formatted Email Notification (`anes.abdelmalek@univ-constantine2.dz`).
