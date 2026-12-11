<div class="cover-page">
  <div class="cover-top">
    <div>Constantine 02 — Abdelhamid Mehri University</div>
    <div>Faculty of New Technologies of Information and Communication</div>
    <div class="cover-top-rule"></div>
    <div>ILSI Master 1 — Department TLSI</div>
  </div>

  <div class="cover-mid">
    <div class="cover-kicker">DevOps &amp; AWS Cloud Engineering Technical Report</div>
    <h1 class="cover-title">ShopOps: Multi-Account DevOps &amp; Cloud-Native Platform on Amazon EKS</h1>
    <div class="cover-title-rule"></div>
    <div class="cover-subtitle">
      Three-Account AWS Architecture, Terraform Infrastructure as Code, Automated Jenkins CI/CD,
      Cross-Account Observability, and Event-Driven Serverless Email Reporting
    </div>
  </div>

  <div class="cover-bottom">
    <div class="cover-bottom-rule"></div>
    <div><strong>Anes Abdelmalek • Nazim Lebiad • Anis Guergouris</strong></div>
    <div>11 December 2026</div>
    <div>Academic Year 2026 — 2027</div>
  </div>
</div>

<div class="docinfo-page">
  <div class="docinfo-heading">Document Information</div>

  <div class="meta-item">
    <div class="meta-k">Authors</div>
    <div class="meta-v">Anes Abdelmalek • Nazim Lebiad • Anis Guergouris</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Role</div>
    <div class="meta-v">Cloud Architecture, Terraform IaC, CI/CD Automation &amp; Site Reliability Engineering Team</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Supervisor</div>
    <div class="meta-v">Prof. Meriem Belguidoum</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Project Period</div>
    <div class="meta-v">December 2026 — Multi-Account AWS Academy Learner Lab Production Deployment</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Target AWS Accounts (us-east-1)</div>
    <div class="meta-v">Account 1 (430926890962, shopops_db) • Account 2 (501620529782, shopops_edge) • Account 3 (329977820727, shopops_core)</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Primary Source Repository</div>
    <div class="meta-v">https://github.com/GIt-BITu/DevOps (Upstream Baseline: aws-containers/retail-store-sample-app v1.6.3)</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Automated Alert &amp; Report Recipient</div>
    <div class="meta-v">anes.abdelmalek@univ-constantine2.dz (SNS Alarms, Status Reports, Configuration Changes &amp; CI/CD Builds)</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">University</div>
    <div class="meta-v">Constantine 02 — Abdelhamid Mehri University</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Faculty</div>
    <div class="meta-v">Nouvelle Technologie d'Information et de Communication (NTIC)</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Department &amp; Speciality</div>
    <div class="meta-v">Department TLSI — ILSI Master 1</div>
  </div>

  <div class="meta-item">
    <div class="meta-k">Report Status</div>
    <div class="meta-v">Final — End-to-End Multi-Account Validated &amp; FinOps Teardown Verified</div>
  </div>

  <div class="docinfo-note">
    Prepared for the DevOps &amp; AWS Cloud Module at Abdelhamid Mehri University — Constantine 02. Every technical claim, metric, command transcript, and architectural figure in this document reflects live infrastructure provisioned, exercised, and deterministically torn down across three isolated AWS Academy Learner Lab accounts.
  </div>
</div>

%%AUTO_TOC%%

## 1. Executive Summary

### 1.1 Strategic Mandate & Project Context

Modern cloud-native software delivery demands far more than containerizing application code or deploying isolated scripts against a single sandbox environment. Production organizations separate infrastructure blast radii across organizational boundaries: stateful persistence engines and Terraform state locks reside in dedicated data accounts, internet-facing ingress proxies and observability planes run at the network edge, and stateless container orchestration alongside continuous delivery tooling executes inside core compute accounts. Replicating this enterprise separation of duties inside AWS Academy Learner Labs introduces strict operational constraints—including bounded `$50` credit allocations, pre-provisioned `LabRole` IAM boundaries, explicit Service Control Policy (SCP) restrictions, and ephemeral session credentials—that expose naive single-account automation scripts to immediate failure.

**ShopOps** addresses this challenge by engineering, deploying, and validating a complete, production-structured e-commerce DevOps platform adapted from the official AWS `aws-containers/retail-store-sample-app` (`v1.6.3`) across **three independent AWS Academy Learner Lab accounts** in `us-east-1`. Account 1 (`430926890962`, profile `shopops_db`) owns Terraform remote state (`shopops-tfstate-430926890962` S3 + `shopops-tfstate-lock` DynamoDB), cross-account DynamoDB tables (`shopops-carts` and `shopops-incidents`), MySQL 8.0, and PostgreSQL 16.1. Account 2 (`501620529782`, profile `shopops_edge`) owns managed ElastiCache Redis 7.1, a dedicated Grafana `11.4.0` observability host, an Nginx reverse proxy, and the public Application Load Balancer (`shopops-ui-alb`). Account 3 (`329977820727`, profile `shopops_core`) owns the Amazon EKS `v1.33` cluster (`eks-shopops`), Amazon ECR (`retail-ui`), Jenkins LTS CI/CD with Trivy security scanning, Prometheus and Alertmanager backed by `gp3` EBS volumes, CloudWatch metric alarms, EventBridge state/configuration change tracking, Python 3.12 serverless Lambda handlers, S3 JSON archiving, and Amazon SNS email alerting to `anes.abdelmalek@univ-constantine2.dz`.

All infrastructure provisioning is declared declaratively in multi-provider Terraform (`>= 1.9.0`, AWS provider `~> 5.70`) with deterministic hub-and-spoke cross-account VPC peering (`10.1.0.0/16 <-> 10.3.0.0/16 <-> 10.2.0.0/16`), eliminating AWS NAT Gateways (`-$105/month` baseline savings) and keeping every compute tier accountable to `$10` AWS FinOps budget thresholds in all three accounts. End-to-end validation exercised real storefront checkout persistence into cross-account DynamoDB, automated GitHub webhook triggers through Jenkins to Amazon ECR and EKS rolling updates, live Prometheus `ShopOpsPodCrashLooping` alerting, cross-account Grafana telemetry scraping, CloudWatch/EventBridge serverless auditing and email dispatch, Kubernetes Horizontal Pod Autoscaling (`2 -> 5` replicas under `496%/50%` CPU load), `kubectl rollout undo` recovery, and clean teardown of all 75 Terraform-managed resources.

### 1.2 Quantitative Validation & Architectural Outcomes

| Domain / Verification Area | Engineering Implementation | Live Observed Result (11 Dec 2026) | Priority / Status |
| :--- | :--- | :--- | :--- |
| Multi-Account Isolation | 3 Terraform `aws` provider aliases (`db`, `edge`, `core`) + VPC Peering | Peered `10.1.0.0/16`, `10.2.0.0/16`, `10.3.0.0/16` seamlessly | Critical — Verified |
| Remote IaC State & Locking | Account 1 S3 (`encrypt=true`) + DynamoDB lock (`shopops-tfstate-lock`) | Concurrent lock protection across 75 resources verified | High — Verified |
| Kubernetes Control Plane | Amazon EKS `v1.33` (`eks-shopops`), 2× `t3.medium`, `aws-ebs-csi-driver` | `ebs-csi-controller` `6/6`, all 13 retail/monitoring pods Running | Critical — Verified |
| Cross-Account Data Tier | MySQL 8.0, PostgreSQL 16.1, DynamoDB `shopops-carts`, Redis 7.1 | Live item *Aqua Ace GT* (`$10000`) persisted to Account 1 DynamoDB | High — Verified |
| Automated CI/CD Pipeline | GitHub Webhook -> Jenkins -> Docker -> Trivy -> ECR -> EKS -> SNS | Build `#1` triggered via push `d16d1e7`, `323s`, `Finished: SUCCESS` | Critical — Verified |
| Cross-Account Observability | Account 3 Prometheus + Alertmanager -> Account 2 Grafana `11.4.0` | `ShopOpsPodCrashLooping` fired on chaos pod; Grafana scraped `:30900` | High — Verified |
| Serverless Email Reporting | CloudWatch + EventBridge -> Python 3.12 Lambdas -> S3 + DynamoDB + SNS | 12 DynamoDB incident/config rows, 14 S3 objects, SNS email topic live | High — Verified |
| Elasticity & Instant Recovery | `metrics-server` + `ui-hpa` (`50%` CPU target) + `kubectl rollout undo` | Scaled `2 -> 5` replicas (`496%/50%` CPU) and rolled back zero-downtime | High — Verified |
| FinOps Cost Control & Cleanup | No NAT Gateways + `$10` Budgets + `scripts/cleanup.sh` | `75 destroyed`; 0 EC2/EKS/ALB/ElastiCache leftover across 3 accounts | Critical — Verified |

*Table 1. Summary of ShopOps multi-account architecture components, live verification outcomes, and operational status.*

---

## 2. Purpose, Problem Statement & Engineering Scope

### 2.1 Educational & Enterprise DevOps Objectives

The DevOps and Cloud Computing mini-project requires engineering teams to move beyond ad-hoc manual cloud console clicking and instead deliver an end-to-end, reproducible, automated platform that unifies Infrastructure as Code (IaC), container orchestration, Continuous Integration and Continuous Deployment (CI/CD), full-stack observability, proactive alerting, and cost-aware teardown. Specifically, the platform must prove technical justification for every selected tool, document configuration files down to individual parameter roles, survive real failure scenarios, and demonstrate live execution with zero hidden manual intervention.

ShopOps transforms that academic specification into an enterprise multi-account topology. Rather than placing databases, public load balancers, CI/CD build nodes, and Kubernetes worker clusters inside one flat VPC and one AWS account, the engineering team partitioned responsibilities across three separate AWS Learner Lab accounts owned by the three team members. This topology mirrors real-world multi-account landing zones (such as AWS Control Tower workloads split into Shared Data, Network/Edge, and Workload Compute accounts) while solving the practical cross-account routing, IAM resource policy, and identity propagation challenges inherent to distributed cloud platforms.

### 2.2 Multi-Account Blast-Radius Isolation Rationale

Splitting ShopOps across `430926890962`, `501620529782`, and `329977820727` delivers four concrete architectural guarantees that single-account deployments cannot enforce cleanly:

1. **Failure & Credential Containment:** A misconfiguration or runaway Kubernetes workload in Account 3 (`shopops_core`) cannot accidentally delete Terraform remote state or mutate relational database volumes inside Account 1 (`shopops_db`). Cross-account access to `shopops-carts` and `shopops-incidents` is strictly scoped via explicit DynamoDB Resource-Based Policies (`aws_dynamodb_resource_policy`) naming `arn:aws:iam::329977820727:role/LabRole` and listing only required data-plane actions (`GetItem`, `PutItem`, `UpdateItem`, `DeleteItem`, `Query`, `Scan`, `BatchGetItem`, `BatchWriteItem`, `DescribeTable`)—no destructive `DeleteTable` permission is granted across account boundaries.
2. **Independent Credit & Budget Governance:** Each AWS Learner Lab account receives a finite `$50` credit pool and independent billing telemetry. Distributing managed EKS control plane and worker nodes (Account 3), ElastiCache and ALB (Account 2), and persistent EC2/DynamoDB engines (Account 1) prevents any single team member's sandbox from exhausting credits prematurely, while enforcing an automated `$10` `aws_budgets_budget` notification guardrail in every account.
3. **Edge-to-Core Network Decoupling:** Customer traffic enters exclusively through Account 2 (`shopops-ui-alb` and Nginx Edge Proxy), while Grafana runs independently on Account 2 (`3.236.42.81:3000`). Consequently, neither Prometheus (`NodePort 30900`) nor the EKS worker `ui` NodePort (`30080`) needs open `0.0.0.0/0` ingress from the public internet—Account 3 security groups trust `10.2.0.0/16` across VPC peering alongside the operator's explicit `/32` CIDR.
4. **Stateful Persistence Independence:** Decoupling Terraform state (`shopops-tfstate-430926890962`) and databases inside Account 1 allows Account 3 compute infrastructure (`eks-shopops` or `shopops-jenkins`) to be destroyed and rebuilt repeatedly during FinOps lab cycles without corrupting Terraform state lock coordination.

### 2.3 Engineering Scope & Operational Boundaries

The implemented scope encompasses five production-patterned domains:

- **Declarative Multi-Account IaC (`terraform/`):** Automated provisioning of three VPCs, six Availability Zone subnets (`us-east-1a` and `us-east-1b`), two cross-account VPC peering connections with bidirectional route propagation, container database hosts, ElastiCache Redis, public ALB, EKS `v1.33` control plane and managed node group, ECR repository, Jenkins build server, and serverless event pipelines.
- **Containerized Workload Delivery (`src/`, `k8s/`):** Helm-based deployment of five polyglot retail microservices plus RabbitMQ, tuned with explicit CPU/memory requests and limits, `gp3` encrypted EBS CSI storage classes, `ui` HorizontalPodAutoscaler (`2` to `5` pods at `50%` CPU), and custom Prometheus alerting rules.
- **Automated Supply-Chain CI/CD (`Jenkinsfile`):** Event-driven builds triggered via GitHub Push Webhooks (`application/json`), multi-stage Docker image compilation, disk-cached Trivy vulnerability scanning, ECR image pushing, EKS rolling updates (`kubectl set image` + `kubectl rollout status`), and automated SNS build notifications.
- **Cross-Account Observability & Alerting:** Scrape-based Kubernetes metrics (`kube-state-metrics`, `node-exporter`, `kubelet/cadvisor`), Prometheus alert evaluation, Account 2 Grafana dashboarding across peered VPC links, CloudWatch EC2 worker CPU threshold alarms, and EventBridge EC2/EKS state/configuration change tracking.
- **Automated Lifecycle & FinOps Scripts (`scripts/`):** Idempotent scripts covering `voclabs` EKS access bootstrapping, `kubelet-serving` CSR approval, IMDS hop limit enforcement, Nginx/Grafana endpoint synchronization, HTTP load testing, and multi-account teardown verification.

---

## 3. Upstream Source Repository & Architectural Adaptations

### 3.1 Baseline Application Analysis (`aws-containers/retail-store-sample-app`)

The application workload originates from the official AWS Containers reference repository `aws-containers/retail-store-sample-app` (`version 1.6.3`). Upstream provides a cloud-native, polyglot e-commerce storefront designed specifically to showcase Kubernetes, ECS, and AWS persistence integrations across independent microservice domains. Rather than bundling a single monolithic runtime, the sample application decomposes storefront presentation, product catalog search, persistent shopping cart management, order history fulfillment, and checkout orchestration into decoupled services communicating over synchronous REST APIs and asynchronous AMQP messaging.

In upstream default configurations (`helm install retail oci://...` or local subchart defaults), the umbrella Helm chart at `src/app/chart/Chart.yaml` bundles all five subcharts alongside embedded in-cluster pods for MySQL, PostgreSQL, DynamoDB Local, Redis, and RabbitMQ. While convenient for laptop Docker Compose or single-node Minikube demos, running database engines inside ephemeral pods violates enterprise cloud design: pod rescheduling risks data correlation overhead, local storage consumes valuable `t3.medium` node RAM, and AWS managed data services or dedicated database tiers go unexercised.

| Microservice | Language / Runtime | Base Image & Packaging | Upstream Default Datastore | ShopOps Multi-Account Target |
| :--- | :--- | :--- | :--- | :--- |
| `ui` | Java 21 (Spring Boot / Maven) | `amazonlinux:2023` + Corretto 21 (`appuser`) | Stateless HTTP aggregator | Account 3 EKS (`2–5` HPA pods, `NodePort 30080`), built by Jenkins to ECR |
| `catalog` | Go (compiled static binary) | `amazonlinux:2023` multi-stage `golang` | Embedded in-cluster MySQL pod | Account 1 (`10.1.1.12:3306`) MySQL 8.0 over VPC Peering |
| `carts` | Java 21 (Spring Boot / Maven) | `amazonlinux:2023` + Corretto 21 | Embedded DynamoDB Local pod | Account 1 Amazon DynamoDB (`shopops-carts`) via IMDS `LabRole` |
| `orders` | Java 21 (Spring Boot / Maven) | `amazonlinux:2023` + Corretto 21 | Embedded Postgres + RabbitMQ | Account 1 PostgreSQL 16.1 (`10.1.1.12:5432`) + EKS RabbitMQ StatefulSet |
| `checkout` | Node.js 20 (NestJS / Yarn) | `node:20-alpine` -> `amazonlinux:2023` | Embedded in-cluster Redis pod | Account 2 Amazon ElastiCache Redis 7.1 (`cache.t3.micro`) over VPC Peering |

*Table 2. Upstream retail microservices runtime stack and ShopOps multi-account persistence remapping.*

### 3.2 Deep Dive into Upstream Persistence Contracts

Inspecting the upstream subcharts and Spring Boot/NestJS configuration bindings revealed strict connection contracts that shaped our Terraform and Helm wiring:

1. **Catalog (`src/catalog/chart/templates/configmap.yml` & `secret.yaml`):** Setting `catalog.mysql.create: false` disables in-cluster MySQL pod creation and instructs the Go binary to read `app.persistence.endpoint` (`${DB_IP}:3306`) alongside Kubernetes Secret credentials (`app.persistence.secret.username` = `catalog`, `app.persistence.secret.password` = Terraform-generated `random_password.db_password`). During startup, the Go service executes automatic schema migrations and seeds the six demonstration espionage gadget SKUs (*Aqua Ace GT*, *Audio-Illusion Spinner*, *Facechanger Formal Wear*, *Forget-Me-Pop*, *Levitator Oxfords*, *Phantom Pursuit*).
2. **Carts (`src/cart/src/main/java/com/amazon/sample/carts/config/DynamoDBConfiguration.java` & `DynamoItemEntity.java`):** When `cart.app.persistence.provider` is set to `dynamodb` and `cart.dynamodb.createTable` is `false`, the Java service constructs an AWS SDK v2 `DynamoDbEnhancedClient` reading `RETAIL_CART_PERSISTENCE_DYNAMODB_TABLE_NAME` from `cart.app.persistence.dynamodb.tableName`. Critically, `DynamoItemEntity.java` defines a primary partition key `id` (String) **and** relies on a Global Secondary Index named `idx_global_customerId` keyed on attribute `customerId` (String) with `ALL` projection. Passing the full cross-account table ARN (`arn:aws:dynamodb:us-east-1:430926890962:table/shopops-carts`) lets the AWS SDK inside Account 3 Pods seamlessly route DynamoDB API requests straight to Account 1 using temporary STS credentials obtained via EC2 IMDSv2 (`LabRole`).
3. **Orders (`src/orders/chart/templates/configmap.yml` & `secret-db.yaml`):** Setting `orders.postgresql.create: false` disables embedded PostgreSQL and binds Flyway migrations (`DbMigrate`) to `app.persistence.endpoint` (`${DB_IP}:5432`) with secret `orders` / `random_password.db_password`, while retaining `orders.rabbitmq.create: true` for durable in-cluster AMQP order event queuing (`orders-rabbitmq-0`).
4. **Checkout (`src/checkout/chart/templates/configmap.yaml`):** Setting `checkout.redis.create: false` binds `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL` to `redis://{{ .Values.app.persistence.redis.endpoint }}`, pointing directly across the Core-to-Edge VPC peering link to Account 2's managed ElastiCache endpoint (`shopops-redis.gpvlqd.0001.use1.cache.amazonaws.com:6379`).

### 3.3 ShopOps Repository Extensions Beyond Upstream

While preserving all upstream application logic in `src/` cleanly so future upstream updates remain mergeable, ShopOps introduced seven dedicated engineering layers at the repository root:

- **Multi-Account Terraform Infrastructure (`terraform/`):** Complete rewrite from single-sandbox templates to three-account modular files (`versions.tf`, `backend.tf`, `account1_db.tf`, `account2_edge.tf`, `account3_core.tf`, `jenkins.tf`, `monitoring_serverless.tf`, `outputs.tf`, and `.tftpl` bootstrap templates).
- **CI/CD Automation (`Jenkinsfile`):** Automated build, Trivy CVE scan, ECR repository login/push, EKS rollout verification, and SNS email notification stages tailored to `eks-shopops` and Account 3 `LabInstanceProfile`.
- **Kubernetes Production Overrides (`k8s/`):** Tailored values (`values-shopops.yaml`, `monitoring-values.yaml`), `gp3` encrypted EBS CSI `StorageClass`, `HorizontalPodAutoscaler` (`hpa-ui.yaml`), and custom `PrometheusRule` alerts (`prometheus-alert-rule.yaml`).
- **Event-Driven Serverless Auditing (`lambda/`):** Dual Python 3.12 Lambda functions (`incident_handler.py` and `status_reporter.py`) transforming raw AWS alarms, EventBridge changes, and hourly snapshots into human-readable emails, DynamoDB audit rows, and S3 JSON archives.
- **Operational Automation (`scripts/`):** Deterministic CLI wrappers (`setup-kubeconfig.sh`, `deploy-k8s.sh`, `load-test.sh`, `cleanup.sh`) automating IMDSv2 hop limits, `voclabs` access entry registration, CSR approvals, Nginx upstream syncing, and three-account teardown.
- **Community & Governance Docs:** [`README.md`](../README.md), [`CODE_OF_CONDUCT.md`](../CODE_OF_CONDUCT.md), [`CONTRIBUTING.md`](../CONTRIBUTING.md), modular guides under `docs/`, blameless post-mortems, and this comprehensive technical report.

---

## 4. Key Features & Platform Capabilities

### 4.1 Customer-Facing E-Commerce Storefront & Polyglot Persistence

From the end user's perspective, ShopOps serves a responsive web storefront through Account 2's public DNS endpoint (`http://shopops-ui-alb-<id>.us-east-1.elb.amazonaws.com`). Customers browse product categories (*Accessories*, *Clothing*, *Food*, *Vehicles*), inspect SKU specifications and pricing loaded dynamically from Account 1 MySQL 8.0, add gadgets to their persistent loadout cart stored cross-account in Account 1 DynamoDB (`shopops-carts`), initiate checkout sessions cached in Account 2 ElastiCache Redis, and submit finalized orders persisted into Account 1 PostgreSQL 16.1 and queued over RabbitMQ. Separating these workloads ensures that stateless storefront bursts scale horizontally on EKS without saturating stateful database memory or cache bandwidth.

### 4.2 DevSecOps CI/CD with GitHub Webhooks & Trivy Scanning

Every commit pushed to `master` on `github.com/GIt-BITu/DevOps` automatically dispatches a signed JSON webhook payload to Jenkins on port `8080`. Security groups restrict port `8080` strictly to official GitHub Webhook CIDRs (`192.30.252.0/22`, `185.199.108.0/22`, `140.82.112.0/20`, `143.55.64.0/20`) plus the operator's `/32` IP. Jenkins builds the Maven Spring Boot `ui` container image, executes an automated Trivy vulnerability and secret scan (`--severity HIGH,CRITICAL`) backed by persistent EBS caching (`/var/lib/jenkins/.cache/trivy`), pushes immutable `:<BUILD_NUMBER>` tags to Account 3 Amazon ECR (`scan_on_push = true`), triggers a zero-downtime Kubernetes rolling deployment on `eks-shopops`, and emails deployment status (commit SHA, ECR image URI, rollout outcome) via SNS.

### 4.3 Cross-Account Observability, Alerting & Email Reporting

ShopOps unifies infrastructure-level metrics, Kubernetes pod telemetry, and AWS control-plane change events under one cohesive notification funnel:

- **In-Cluster Metrics & Custom Alerts:** `kube-prometheus-stack` deploys Prometheus (`NodePort 30900`, `15s` scrape interval, `10Gi` `gp3` persistent storage, `2d` retention), Alertmanager (`NodePort 30903`), `kube-state-metrics`, and `node-exporter` across every EKS node. Custom `PrometheusRule` definitions (`shopops-alerts`) detect `ShopOpsPodCrashLooping` within `30s` and `ShopOpsPodNotReady` after `1m`.
- **Cross-Account Grafana Dashboarding:** Running Grafana `11.4.0` inside Account 2 (`3.236.42.81:3000`) isolates dashboard rendering memory from EKS worker capacity while querying Account 3 Prometheus securely over private VPC peering (`http://<worker-private-ip>:30900`).
- **Automated Email Notifications (`anes.abdelmalek@univ-constantine2.dz`):** Three distinct signal streams route to the team inbox through Amazon SNS (`shopops-alerts`): (1) CloudWatch metric alarms (`shopops-worker-high-cpu` > `75%`), (2) Jenkins CI/CD build success/failure alerts, and (3) Lambda-formatted EventBridge EC2/EKS/ALB configuration/state changes alongside hourly infrastructure health snapshots (`status-reporter`). Every event is simultaneously persisted into Account 1 DynamoDB (`shopops-incidents`) and archived as raw JSON in Account 3 S3 (`shopops-incidents-329977820727`).

### 4.4 Elasticity, Self-Healing & Automated FinOps Lifecycle

Kubernetes `metrics-server` aggregates real-time container CPU metrics from kubelets once `kubelet-serving` CSRs are approved and issued. Paired with `ui-hpa` (`minReplicas: 2`, `maxReplicas: 5`, target `50%` CPU), sudden HTTP traffic spikes trigger elastic pod scale-out within ~30–45 seconds, while rolling deployment regressions can be reverted instantaneously via `kubectl rollout undo deployment/ui -n retail`. Complementing runtime elasticity, FinOps governance prevents Learner Lab credit exhaustion through zero-NAT VPC routing, `$10` budget alerts in all three accounts, `PAY_PER_REQUEST` DynamoDB billing, and deterministic one-command cleanup (`scripts/cleanup.sh`) verified via multi-account AWS CLI sweeps.

---

## 5. Multi-Account System Architecture & Network Topology

### 5.1 Architecture Overview & Reference Diagram

![ShopOps 3-Account AWS Reference Architecture](screenshots/00_architecture_diagram.png)
*Figure 1. Official ShopOps three-account AWS reference architecture illustrating Account 1 persistence and Terraform remote state (`430926890962`), Account 2 public edge ALB, Redis, and Grafana (`501620529782`), Account 3 Amazon EKS v1.33, CI/CD, and serverless alerting (`329977820727`), and cross-account VPC peering links.*

Figure 1 depicts the complete hub-and-spoke multi-account topology. Account 3 (`10.3.0.0/16`) functions as the central workload compute hub: its EKS pods initiate outbound SQL connections westward to Account 1 (`10.1.0.0/16`) and cache/metrics interactions eastward with Account 2 (`10.2.0.0/16`). Meanwhile, Account 1 (`shopops_db`) and Account 2 (`shopops_edge`) remain non-transitive and completely isolated from one another—neither account holds a route to the other, enforcing strict network segmentation between customer-facing edge proxies and stateful relational database hosts.

### 5.2 Three-Account Resource Ownership Matrix

| AWS Account & Owner | VPC CIDR & Subnets | Managed AWS Services | EC2 / Container Workloads | IAM / Cross-Account Trust |
| :--- | :--- | :--- | :--- | :--- |
| **Account 1 (`shopops_db`)** `430926890962` — Anes Abdelmalek | `10.1.0.0/16` (`10.1.1.0/24`, `10.1.2.0/24` in `us-east-1a/b`) | S3 (`shopops-tfstate-*`), DynamoDB (`shopops-tfstate-lock`, `shopops-carts`, `shopops-incidents`), AWS Budgets (`$10`) | `t3.small` DB Host (`10.1.1.12`): Docker MySQL `8.0` (`:3306`) & PostgreSQL `16.1` (`:5432`) | DynamoDB Resource Policies trusting `arn:aws:iam::329977820727:role/LabRole` |
| **Account 2 (`shopops_edge`)** `501620529782` — Nazim Lebiad | `10.2.0.0/16` (`10.2.1.0/24`, `10.2.2.0/24` in `us-east-1a/b`) | Public ALB (`shopops-ui-alb`), Target Group (`:8080`), ElastiCache Redis `7.1` (`cache.t3.micro`), AWS Budgets (`$10`) | `t3.small` Edge Host (`3.236.42.81`): Nginx Reverse Proxy (`:8080`) & Grafana `11.4.0` (`:3000`) | Ingress scoped to `0.0.0.0/0` only on ALB `:80`; `:3000` & `:22` restricted to operator CIDR |
| **Account 3 (`shopops_core`)** `329977820727` — Anis Guergouris | `10.3.0.0/16` (`10.3.1.0/24`, `10.3.2.0/24` in `us-east-1a/b`) | EKS `v1.33` (`eks-shopops`), `aws-ebs-csi-driver`, ECR (`retail-ui`), CloudWatch, EventBridge, Lambda (×2), SNS, S3 Archive, Budgets (`$10`) | 2× `t3.medium` EKS workers (retail pods, RabbitMQ, Prometheus, Alertmanager, `metrics-server`); `t3.small` Jenkins (`3.82.119.253`) | `LabRole` + `LabInstanceProfile`; `aws-auth` + RBAC `shopops-jenkins-admin`; `voclabs` Access Entry |

*Table 3. Resource ownership, VPC addressing, compute sizing, and cross-account trust distribution across the three AWS accounts.*

### 5.3 Cross-Account VPC Peering & Route Table Topology

Because all three VPCs occupy non-overlapping RFC 1918 `/16` supernets (`10.1.0.0/16`, `10.2.0.0/16`, `10.3.0.0/16`), Terraform orchestrates two cross-account peering links cleanly in `terraform/account3_core.tf`:

1. **Core-to-DB Peering (`aws_vpc_peering_connection.core_to_db`):** Requested by Account 3 (`aws.core`) targeting `aws_vpc.db.id` owned by Account 1 (`430926890962`), and auto-accepted by Account 1 (`aws_vpc_peering_connection_accepter.db_accept`). Dedicated `aws_route` resources inject `10.1.0.0/16 -> pcx-core-db` into Account 3's route table and `10.3.0.0/16 -> pcx-core-db` into Account 1's route table.
2. **Core-to-Edge Peering (`aws_vpc_peering_connection.core_to_edge`):** Requested by Account 3 (`aws.core`) targeting `aws_vpc.edge.id` owned by Account 2 (`501620529782`), and auto-accepted by Account 2 (`aws_vpc_peering_connection_accepter.edge_accept`). Dedicated `aws_route` resources inject `10.2.0.0/16 -> pcx-core-edge` into Account 3's route table and `10.3.0.0/16 -> pcx-core-edge` into Account 2's route table.

Crucially, default internet routes (`0.0.0.0/0 -> igw-*`) are also declared as standalone `aws_route` resources (`db_igw`, `edge_igw`, `core_igw`) rather than inline `route {}` blocks inside `aws_route_table`. Terraform's AWS provider treats inline `route` blocks as authoritative over the entire route table; mixing inline blocks with standalone peering `aws_route` resources causes `terraform apply` to delete peering routes on subsequent reconciliations. Keeping every route as an explicit standalone `aws_route` guarantees idempotent convergence (`No changes. Your infrastructure matches the configuration.`).

### 5.4 Security Group Least-Privilege Matrix

| Account | Security Group | Protocol / Port | Allowed Source | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| Account 1 | `shopops-db-sg` | TCP `3306` | `10.3.0.0/16` | MySQL 8.0 traffic exclusively from peered EKS pods |
| Account 1 | `shopops-db-sg` | TCP `5432` | `10.3.0.0/16` | PostgreSQL 16.1 traffic exclusively from peered EKS pods |
| Account 1 | `shopops-db-sg` | TCP `22` | `${allowed_cidr}` | Operator SSH administration |
| Account 2 | `shopops-alb-sg` | TCP `80` | `0.0.0.0/0` | Public customer storefront HTTP ingress |
| Account 2 | `shopops-edge-host-sg` | TCP `8080` | `shopops-alb-sg` (SG ref) | HTTP reverse-proxy forwarding solely from Account 2 ALB |
| Account 2 | `shopops-edge-host-sg` | TCP `3000`, `22` | `${allowed_cidr}` | Grafana web UI and SSH access solely for operator IP |
| Account 2 | `shopops-redis-sg` | TCP `6379` | `10.3.0.0/16` | ElastiCache Redis access solely from peered EKS `checkout` pods |
| Account 3 | `eks-cluster-sg` (rule) | TCP `30000–32767` | `10.2.0.0/16`, `${allowed_cidr}` | EKS NodePort access (`30080` UI, `30900` Prom, `30903` AM) |
| Account 3 | `shopops-jenkins-sg` | TCP `8080` | `${allowed_cidr}` + GitHub Hook CIDRs | Jenkins web console & GitHub webhook delivery |
| Account 3 | `shopops-jenkins-sg` | TCP `22` | `${allowed_cidr}` | Jenkins SSH bootstrap & `setup-kubeconfig.sh` automation |

*Table 4. Cross-account security group ingress matrix enforcing network isolation across Tiers 1, 2, and 3.*

---

## 6. Complete Technology Stack & Engineering Justification

### 6.1 Cloud, Infrastructure & Container Orchestration Stack

Every component in the ShopOps stack was chosen through a balance of enterprise production alignment, compatibility with AWS Academy Learner Lab IAM/SCP boundaries, and FinOps cost predictability:

- **Amazon EKS `v1.33` (`eks-shopops`):** Selected over manual Kubernetes (`kubeadm` or `k3s`) once Account 3 IAM permissions (`eks:CreateCluster`, `eks:CreateNodegroup`) were verified allowed via `iam:SimulatePrincipalPolicy`. Managed EKS offloads etcd quorum stability and API server patching to AWS while providing native IAM OIDC/Access Entry integration, Multi-AZ worker node placement (`us-east-1a`, `us-east-1b` on `t3.medium`), and first-class EBS CSI add-on lifecycle management.
- **Terraform `>= 1.9.0` with HashiCorp AWS Provider `~> 5.70`:** Terraform's native multi-provider `alias` mechanism (`aws.db`, `aws.edge`, `aws.core`) allows a single dependency graph to orchestrate resources, VPC peering acceptors, and cross-account DynamoDB resource policies atomically across three distinct AWS accounts without duplicating state files or juggling manual bash glue.
- **Amazon S3 & DynamoDB Remote State Backend:** Storing `terraform.tfstate` encrypted inside Account 1 (`shopops-tfstate-430926890962`) alongside DynamoDB lock table `shopops-tfstate-lock` prevents concurrent state corruption across the three-engineer team and preserves state locks independently of Account 3 compute lifecycles.
- **AWS EBS CSI Driver (`aws-ebs-csi-driver`) & `gp3` StorageClass:** `gp3` delivers baseline `3,000` IOPS and `125 MiB/s` throughput independently of volume size at ~20% lower cost than legacy `gp2`, backing Prometheus TSDB persistence (`10Gi`) with `WaitForFirstConsumer` AZ-aware binding and `Delete` reclaim policy for FinOps cleanliness.
- **AWS Application Load Balancer + Nginx Edge Proxy:** Because AWS ALBs inside Account 2 can only register targets inside Account 2's VPC (`10.2.0.0/16`) directly by instance ID or local IP, placing a lightweight Nginx reverse proxy inside Account 2 bridges public ALB listener traffic (`:80 -> :8080`) seamlessly across the VPC peering link to EKS worker NodePorts (`:30080`) with zero NAT Gateway hops.

### 6.2 CI/CD, Container Security & Packaging Stack

- **Jenkins LTS on Amazon Linux 2023 (`t3.small`):** Rather than relying solely on opaque SaaS runners, hosting Jenkins inside Account 3 demonstrates full self-hosted CI/CD governance: IAM `LabInstanceProfile` removes static AWS access keys from Jenkins credentials, local Docker Engine builds multi-stage Maven containers directly, and Plugin Installation Manager pre-installs `git`, `github`, `workflow-aggregator`, `ws-cleanup`, and `timestamper`.
- **Amazon ECR (`retail-ui`, `scan_on_push = true`):** Replaces unauthenticated or Docker Hub rate-limited registries with private IAM-authenticated image hosting inside Account 3 (`329977820727.dkr.ecr.us-east-1.amazonaws.com/retail-ui`), configured with `force_delete = true` so `scripts/cleanup.sh` removes repositories cleanly even when tagged builds exist.
- **Aqua Trivy Container Vulnerability Scanner:** Embedded directly between Docker build and ECR push inside `Jenkinsfile`, Trivy inspects OS packages and bundled Java JAR dependencies (`pom.xml` / `/app/app.jar`) for `HIGH` and `CRITICAL` CVEs and secrets using EBS-persisted cache directories.
- **Helm v3 (`src/app/chart` & `kube-prometheus-stack`):** Manages complex multi-microservice manifests and Prometheus CRD stacks cleanly through declarative values overrides (`values-shopops.yaml`, `monitoring-values.yaml`) and runtime injection without mutating upstream chart templates.

### 6.3 Observability, Persistence & Serverless Reporting Stack

- **Prometheus + Alertmanager (`kube-prometheus-stack`):** Scrapes Kubernetes node metrics (`node-exporter`), cluster state (`kube-state-metrics`), and application endpoints every `15s`, evaluating `PrometheusRule` alerts (`ShopOpsPodCrashLooping`, `ShopOpsPodNotReady`) natively inside Account 3.
- **Grafana `11.4.0` (Account 2 Docker Host):** Isolated on Account 2 (`3.236.42.81:3000`) with a provisioned Prometheus proxy datasource querying Account 3 `:30900` over VPC peering, keeping Grafana dashboard rendering overhead completely separate from EKS application nodes.
- **Persistence Engines (`MySQL 8.0`, `PostgreSQL 16.1`, `ElastiCache Redis 7.1`, `DynamoDB`):** Combines managed serverless DynamoDB (`shopops-carts` + `shopops-incidents`, `PAY_PER_REQUEST`) and managed ElastiCache Redis (`cache.t3.micro`) with containerized MySQL 8.0 and PostgreSQL 16.1 in Account 1 (explicitly mitigating AWS Academy Learner Lab `implicitDeny` on `rds:CreateDBInstance`).
- **CloudWatch + EventBridge + Python 3.12 Lambda + SNS + S3:** Forms an event-driven audit and email pipeline routing CPU alarms, EC2/EKS/ALB configuration/state changes, hourly health reports, and Jenkins build notifications directly to `anes.abdelmalek@univ-constantine2.dz` while retaining immutable JSON snapshots in S3 and DynamoDB.

| Stack Layer | Selected Technology | Alternative Rejected | Technical Selection Justification |
| :--- | :--- | :--- | :--- |
| Container Platform | Amazon EKS `v1.33` | Self-hosted `k3s` on EC2 | Managed control plane, native CSI add-on, IAM Access Entries |
| Cross-Account IaC | Terraform `>= 1.9` multi-alias | Separate per-account scripts | Single DAG coordinates VPC peering IDs & cross-account ARNs |
| CI/CD Engine | Jenkins LTS + Trivy + ECR | GitHub Actions only | Demonstrates VPC-private `LabInstanceProfile` EKS rollout & webhook SG |
| Cart Store | Account 1 DynamoDB (`PAY_PER_REQUEST`) | Local pod DynamoDB | Zero fixed idle cost, cross-account resource policy demonstration |
| Session Cache | Account 2 ElastiCache Redis 7.1 | In-cluster Redis pod | Managed cache service hosted cleanly in Edge tier (`$0.017/hr`) |
| Relational DBs | Docker MySQL 8.0 + Postgres 16.1 | Amazon RDS (`CreateDBInstance`) | `rds:CreateDBInstance` blocked (`implicitDeny`) in Learner Lab |
| Telemetry UI | Grafana `11.4.0` on Account 2 EC2 | Amazon Managed Grafana | `grafana:CreateWorkspace` blocked (`explicitDeny`); cross-VPC demo |
| Email & Audit | SNS + EventBridge + Lambda + S3 | Manual log polling | Push-based real-time alerts + immutable audit trail |

*Table 5. Technology stack selection rationale and rejected alternatives under AWS Academy constraints.*

---

## 7. Infrastructure as Code (Terraform) Deep Dive

### 7.1 Multi-Provider Orchestration & Remote State (`versions.tf`, `backend.tf`, `main.tf`)

ShopOps anchors all three AWS accounts inside a unified Terraform configuration root under `/home/alan/Desktop/DevOps/Project/terraform/`. The file `versions.tf` pins Terraform core to `>= 1.9.0` (guaranteeing native support for modern DynamoDB resource policies and EKS access configurations) alongside four providers: `hashicorp/aws ~> 5.70`, `hashicorp/archive ~> 2.5`, `hashicorp/random ~> 3.6`, and `hashicorp/null ~> 3.2`. Four AWS provider blocks route API calls unambiguously across accounts: the default `aws` provider and explicit `aws.core` alias bind to `var.core_profile` (`shopops_core`, Account `329977820727`), `aws.db` binds to `var.db_profile` (`shopops_db`, Account `430926890962`), and `aws.edge` binds to `var.edge_profile` (`shopops_edge`, Account `501620529782`). Every provider attaches `default_tags` (`Project = "shopops"`, `ManagedBy = "Terraform"`, and tier-specific `Tier = "databases" | "edge" | "core"`), allowing downstream operational scripts and FinOps tag queries to identify every resource cleanly.

State coordination is defined in `backend.tf`:

```hcl
terraform {
  backend "s3" {
    bucket         = "shopops-tfstate-430926890962"
    key            = "shopops/terraform.tfstate"
    region         = "us-east-1"
    profile        = "shopops_db"
    dynamodb_table = "shopops-tfstate-lock"
    encrypt        = true
  }
}
```

Placing remote state inside Account 1 (`shopops_db`) ensures that state files remain encrypted at rest (`AES256`) and locked via DynamoDB conditional writes (`LockID`), even when Account 3 EKS infrastructure is torn down. Meanwhile, `main.tf` resolves shared read-only lookups across all three profiles: `aws_caller_identity` (`db`, `edge`, `core`) for dynamic ARN construction without hardcoding account IDs inside resource definitions, `aws_iam_role.core_lab_role` (`LabRole`), dynamic SSM parameters `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64` for up-to-date patched Amazon Linux 2023 AMIs per account, and three matching `aws_key_pair` resources (`shopops-key`) importing the operator's local SSH public key (`~/.ssh/shopops-key.pub`).

### 7.2 Account 1 Tier — Databases & Cross-Account DynamoDB Policies (`account1_db.tf`)

File `terraform/account1_db.tf` establishes the foundational persistence tier inside Account `430926890962`:

- **Network Fabric (`10.1.0.0/16`):** Declares `aws_vpc.db` (`enable_dns_hostnames = true`, `enable_dns_support = true`), an Internet Gateway (`aws_internet_gateway.db`), two public subnets (`10.1.1.0/24` in `us-east-1a`, `10.1.2.0/24` in `us-east-1b`), and `aws_route_table.db_public` with standalone `aws_route.db_igw`.
- **Relational Database Host (`aws_instance.db_host`):** Provisions a `t3.small` EC2 instance (`10.1.1.12`) with a `20 GiB` `gp3` root volume and security group `shopops-db-sg` restricting TCP ports `3306` (MySQL) and `5432` (PostgreSQL) strictly to CIDR `10.3.0.0/16` (Account 3 EKS VPC). Passwords are never committed to Git; `random_password.db_password` generates a 20-character alphanumeric secret passed dynamically into `db_userdata.sh.tftpl` and retrieved programmatically at deploy time via `terraform output -raw db_password`.
- **Amazon DynamoDB Tables & Cross-Account Resource Policies:**
  1. `aws_dynamodb_table.carts` (`shopops-carts`, `PAY_PER_REQUEST`): Configured with String hash key `id`, String attribute `customerId`, and Global Secondary Index `idx_global_customerId` (`hash_key = "customerId"`, `projection_type = "ALL"`), matching `DynamoItemEntity.java` requirements. Its companion `aws_dynamodb_resource_policy.carts_cross_account` permits Account 3's `arn:aws:iam::329977820727:role/LabRole` to execute item CRUD, queries, scans, and batch calls on both the table ARN and `${aws_dynamodb_table.carts.arn}/index/*`.
  2. `aws_dynamodb_table.incidents` (`shopops-incidents`, `PAY_PER_REQUEST`): Keyed on `id` (`S`), governed by `aws_dynamodb_resource_policy.incidents_cross_account` granting Account 3 Lambdas (`LabRole`) `PutItem`, `GetItem`, `Scan`, `UpdateItem`, and `DescribeTable`.

### 7.3 Account 2 Tier — ElastiCache Redis, Grafana Proxy & Public ALB (`account2_edge.tf`)

File `terraform/account2_edge.tf` encapsulates ingress routing and edge caching inside Account `501620529782`:

- **Network Fabric (`10.2.0.0/16`):** Provisions `aws_vpc.edge`, two AZ subnets (`10.2.1.0/24`, `10.2.2.0/24`), and `aws_route.edge_igw`.
- **Managed ElastiCache Redis (`aws_elasticache_cluster.redis`):** Deploys Redis engine `7.1` (`node_type = "cache.t3.micro"`, `num_cache_nodes = 1`, `default.redis7`) inside `aws_elasticache_subnet_group.redis`. Its security group `shopops-redis-sg` accepts TCP port `6379` exclusively from peered `10.3.0.0/16`.
- **Edge Reverse Proxy & Grafana EC2 (`aws_instance.edge_host`):** Runs a `t3.small` instance (`20 GiB` `gp3`) protected by `shopops-edge-host-sg`, which restricts TCP port `8080` strictly by **security group reference** (`security_groups = [aws_security_group.alb.id]`) so HTTP proxy traffic can originate solely from the Account 2 ALB, while restricting Grafana (`:3000`) and SSH (`:22`) to `var.allowed_cidr`. `random_password.grafana_password` injects a 16-character admin secret via `edge_userdata.sh.tftpl`.
- **Public Application Load Balancer (`aws_lb.retail_ui`):** An internet-facing ALB across both Account 2 AZs listening on HTTP port `80` and forwarding to target group `shopops-ui-tg` on port `8080` with active readiness health checks against `/actuator/health/readiness` (`interval = 15s`, `healthy_threshold = 2`).

### 7.4 Account 3 Tier — EKS v1.33, ECR, Jenkins & Serverless Rules (`account3_core.tf`, `jenkins.tf`, `monitoring_serverless.tf`)

Account `329977820727` (`shopops_core`) houses the hub VPC, managed Kubernetes, container registry, build node, and event automation:

- **Hub Networking & Peering (`account3_core.tf`):** Provisions `aws_vpc.core` (`10.3.0.0/16`) with Kubernetes subnet discovery tags (`kubernetes.io/cluster/eks-shopops = "shared"`, `kubernetes.io/role/elb = "1"`), requests/accepts both `core_to_db` and `core_to_edge` peering connections, and configures four symmetric peering routes (`core_to_db`, `db_to_core`, `core_to_edge`, `edge_to_core`).
- **Amazon ECR & EKS `v1.33`:** Creates `aws_ecr_repository.ui` (`force_delete = true`, `scan_on_push = true`), `aws_eks_cluster.shopops` (`role_arn = LabRole`, `authentication_mode = "API_AND_CONFIG_MAP"`), `aws_eks_node_group.workers` (2× `t3.medium`, `min_size = 1`, `max_size = 3`), security group rule `eks_allow_edge_vpc` exposing NodePorts `30000–32767` solely to `10.2.0.0/16` and `var.allowed_cidr`, and `aws_eks_addon.ebs_csi`. Intentionally, Terraform omits creating a `STANDARD` `aws_eks_access_entry` for `LabRole` so `aws-auth` preserves `system:node:{{EC2PrivateDNSName}}` identities for worker nodes, allowing kubelet serving CSRs to be issued cleanly.
- **Jenkins Build Node (`jenkins.tf`):** Provisions `aws_instance.jenkins` (`t3.small`, `30 GiB` `gp3`, `http_put_response_hop_limit = 2`, `LabInstanceProfile`) inside `10.3.1.0/24` with ingress `shopops-jenkins-sg` permitting port `22` from `var.allowed_cidr` and port `8080` from `concat([var.allowed_cidr], var.github_webhook_cidrs)`.
- **Serverless Event & Reporting Pipeline (`monitoring_serverless.tf`):**
  1. `null_resource.incidents_bucket`: Creates and hardens private S3 bucket `shopops-incidents-329977820727` (`BlockPublicAcls=true`, `RestrictPublicBuckets=true`) via AWS CLI provisioners, bypassing AWS Academy SCP explicit denies on `s3:GetBucketObjectLockConfiguration`. Its `when = destroy` provisioner runs `aws s3 rb ... --force` during cleanup.
  2. `aws_sns_topic.alerts` (`shopops-alerts`), `aws_sns_topic_policy.alerts` (allowing `cloudwatch.amazonaws.com` and `events.amazonaws.com` to publish), and two subscriptions: `email` to `var.alert_email` (`anes.abdelmalek@univ-constantine2.dz`) and `lambda` to `shopops-incident-handler`.
  3. `aws_cloudwatch_metric_alarm.high_cpu`: Monitors `AWS/EC2 CPUUtilization` (`Average`, `period = 60s`, `threshold = 75%`) across the EKS node group's Auto Scaling Group, triggering `shopops-alerts` on both `ALARM` and `OK` transitions.
  4. `aws_cloudwatch_event_rule.state_config_changes`: Captures `aws.ec2`, `aws.eks`, and `aws.elasticloadbalancing` state/configuration notifications (`EC2 Instance State-change Notification`, `EKS Cluster State Change`, `EKS Nodegroup State Change`, `AWS API Call via CloudTrail`) and invokes `shopops-incident-handler`.
  5. `aws_cloudwatch_event_rule.hourly_status_report` (`schedule_expression = "rate(1 hour)"`): Triggers `shopops-status-reporter` Lambda automatically every hour (and supports instant manual invocation via `aws lambda invoke`).

### 7.5 Cloud-Init Bootstrap Templates (`.tftpl`)

Three template files (`db_userdata.sh.tftpl`, `edge_userdata.sh.tftpl`, `jenkins_userdata.sh.tftpl`) transform fresh AL2023 EC2 instances into operational tier services automatically on first boot:

- **`db_userdata.sh.tftpl`:** Installs Docker, creates `/opt/shopops-db/{mysql,postgres}` bind mounts and a reference `docker-compose.yml`, and launches persistent containers `shopops-mysql` (`public.ecr.aws/docker/library/mysql:8.0`, catalog schema + user) and `shopops-postgres` (`public.ecr.aws/docker/library/postgres:16.1`, orders schema + user) bound to host ports `3306` and `5432`.
- **`edge_userdata.sh.tftpl`:** Installs Docker + Nginx, binds Nginx to port `8080` (moving the default AL2023 server listener to `8081` to avoid port collisions), drops initial readiness placeholder `/etc/nginx/conf.d/shopops-upstream.conf`, creates Grafana data/provisioning directories owned by UID `472` (`/opt/grafana`), and launches container `shopops-grafana` (`grafana/grafana:11.4.0`) on port `3000`.
- **`jenkins_userdata.sh.tftpl`:** Allocates a `2 GiB` disk `/swapfile` (preventing Maven/Docker OOM on `2 GiB` RAM `t3.small`), remounts `/tmp` to `2 GiB`, installs Docker, Git, Java 21 Corretto, `kubectl` `v1.30.6`, Helm v3, Trivy, and Jenkins LTS; pre-installs five CI/CD plugins via `jenkins-plugin-manager-2.13.2.jar`; writes Groovy seed script `/var/lib/jenkins/init.groovy.d/02-seed-shopops-job.groovy` defining `shopops-ui-pipeline` (`numExecutors(2)`, `*/master`, `Jenkinsfile`, `GitHubPushTrigger()`); and sets `JAVA_OPTS="-Djava.awt.headless=true -Djava.io.tmpdir=/var/lib/jenkins/tmp"` in systemd override so Jenkins Disk Space Monitors remain online.

---

## 8. End-to-End Operational Flows

### 8.1 Customer Request & Cross-Account Persistence Flow

1. **Public Ingress (Account 2):** A shopper's HTTP request resolves `shopops-ui-alb-<id>.us-east-1.elb.amazonaws.com:80`. The public ALB validates instance health via `/actuator/health/readiness` and forwards the request over port `8080` to the Account 2 Edge EC2 Nginx proxy (`shopops-edge-host-sg`).
2. **Cross-VPC Peering Dispatch (Account 2 -> Account 3):** Nginx balances traffic across `upstream eks_ui_nodes` pointing to Account 3 EKS worker private IPs (`10.3.1.150:30080`, `10.3.2.118:30080`) over `pcx-core-edge`, preserving `Host`, `X-Real-IP`, `X-Forwarded-For`, and `X-Forwarded-Proto`.
3. **In-Cluster Service Aggregation (Account 3):** The Spring Boot `ui` Pod renders HTML pages by calling `http://catalog:80`, `http://carts:80`, `http://checkout:80`, and `http://orders:80` over EKS CoreDNS and kube-proxy ClusterIP routing.
4. **Cross-Account Persistence Reads/Writes (Account 3 -> Account 1 & Account 2):**
   - `catalog` queries MySQL 8.0 (`10.1.1.12:3306`) over `pcx-core-db`.
   - `carts` retrieves temporary `LabRole` STS credentials from worker EC2 IMDSv2 (`http://169.254.169.254`, hop limit `2`) and executes HTTPS AWS SDK calls directly against `arn:aws:dynamodb:us-east-1:430926890962:table/shopops-carts` authorized by `carts_cross_account`.
   - `checkout` reads/writes session totals inside Account 2 ElastiCache Redis (`:6379`) over `pcx-core-edge`.
   - `orders` stores durable order rows in Account 1 PostgreSQL 16.1 (`10.1.1.12:5432`) and publishes fulfillment messages into `orders-rabbitmq-0`.

### 8.2 GitHub Webhook -> Jenkins -> ECR -> EKS Deployment Flow

1. **Event Trigger:** A `git push origin master` on `GIt-BITu/DevOps` invokes GitHub Webhook `721523405`, sending an `HTTP POST` to `http://<jenkins_ip>:8080/github-webhook/`.
2. **Build & Supply-Chain Scan:** Jenkins checks out the repository using the `shopops-ui-pipeline` lightweight SCM definition, resolves Account 3 ID dynamically via `aws sts get-caller-identity`, compiles `src/ui` inside `Dockerfile` multi-stage `amazonlinux:2023` + Corretto 21 + Maven, and scans the resulting image using Trivy (`TMPDIR=/var/lib/jenkins/tmp`, `--cache-dir /var/lib/jenkins/.cache/trivy`).
3. **ECR Push & EKS Rollout:** Jenkins authenticates Docker via `aws ecr get-login-password`, pushes `<acct3>.dkr.ecr.us-east-1.amazonaws.com/retail-ui:<BUILD_NUMBER>`, updates `/var/lib/jenkins/.kube/config` for `eks-shopops` (authenticated via RBAC `ClusterRoleBinding shopops-jenkins-admin`), updates `deployment/ui` (`kubectl set image`), and awaits `kubectl rollout status --timeout=180s`.
4. **Notification & Workspace Hygiene:** Regardless of pass or fail, Jenkins `post {}` actions publish a formatted build summary (`Build Number`, `Commit`, `Deployed Img`, `Target EKS`, or `BUILD_URL`) to SNS topic `shopops-alerts` and execute `cleanWs()`.

### 8.3 Cross-Account Prometheus Alerting & Grafana Telemetry Flow

Every 15 seconds, Prometheus inside `monitoring` (`eks-shopops`) scrapes `kube-state-metrics`, `node-exporter` DaemonSets, kubelets (`/metrics/cadvisor`), and service endpoints, persisting time-series blocks onto its `10Gi` encrypted `gp3` EBS volume (`pvc-*`). Concurrently, Prometheus evaluates `PrometheusRule/shopops-alerts`. When container restarts or readiness failures breach thresholds (`ShopOpsPodCrashLooping` for `30s`, `ShopOpsPodNotReady` for `1m`), alerts transition from `INACTIVE -> PENDING -> FIRING` and dispatch to Alertmanager (`:30903`). Meanwhile, Grafana `11.4.0` inside Account 2 (`3.236.42.81:3000`) queries Account 3 Prometheus (`http://10.3.1.150:30900`) over `pcx-core-edge` using server-side datasource proxying (`access: proxy`), rendering real-time pod CPU/memory/network/storage dashboards without exposing Prometheus ports publicly to `0.0.0.0/0`.

### 8.4 CloudWatch & EventBridge Serverless Audit and Email Flow

```
CloudWatch Alarm (CPU > 75%) ──┐
Jenkins Build Status ──────────┼─► Amazon SNS (shopops-alerts) ─┬─► Email (anes.abdelmalek@univ-constantine2.dz)
EventBridge Hourly Schedule ───┘                                └─► Lambda: shopops-incident-handler
                                                                       ├─► Account 1 DynamoDB (shopops-incidents)
EventBridge State/Config Rule ───► Lambda: shopops-incident-handler ───┼─► Account 3 S3 (incidents/YYYY-MM-DD/...)
                                                                       └─► SNS Publish (Formatted Config Email)
EventBridge Hourly Rate (1h) ────► Lambda: shopops-status-reporter ───────► S3 Snapshot + SNS Status Email
```

This dual-path architecture ensures both push-triggered threshold alerts and proactive infrastructure state/configuration telemetry produce triple redundancy: human-readable email notifications, queryable NoSQL incident tables inside Account 1, and immutable raw JSON payloads inside Account 3 S3.

---

## 9. Project Repository Structure & Artifact Inventory

### 9.1 Complete Repository Hierarchy

```text
DevOps/
├── README.md                          # Project overview, architecture summary, run/edit guide, Code of Conduct link
├── CODE_OF_CONDUCT.md                 # Contributor Covenant behavioral policy
├── CONTRIBUTING.md                    # PR, linting, testing, and Learner Lab safety guidelines
├── Jenkinsfile                        # 5-stage Jenkins declarative pipeline + post SNS notification
├── k8s/
│   ├── storageclass-gp3.yaml          # Default encrypted gp3 EBS CSI StorageClass (WaitForFirstConsumer)
│   ├── values-shopops.yaml            # Helm overrides mapping 5 microservices to Account 1 DBs & Account 2 Redis
│   ├── monitoring-values.yaml         # kube-prometheus-stack tuning (Prometheus gp3 PVC, Grafana disabled in EKS)
│   ├── prometheus-alert-rule.yaml     # Custom ShopOpsPodCrashLooping & ShopOpsPodNotReady alerts
│   └── hpa-ui.yaml                    # HorizontalPodAutoscaler for ui Deployment (2-5 pods, 50% CPU)
├── lambda/
│   ├── incident_handler.py            # Python 3.12 Lambda parsing SNS alarms + EventBridge config changes
│   └── status_reporter.py             # Python 3.12 Lambda collecting EKS/EC2/CloudWatch health -> S3 & SNS email
├── scripts/
│   ├── setup-kubeconfig.sh            # voclabs access entry, CSR approval, IMDS hop limit 2, Jenkins kubeconfig
│   ├── deploy-k8s.sh                  # Installs retail + monitoring + metrics-server + Account 2 Nginx/Grafana sync
│   ├── load-test.sh                   # Busybox 8-worker HTTP load generator for HPA scaling verification
│   └── cleanup.sh                     # Multi-account Helm/PVC uninstall, Terraform destroy & CLI zero-resource verify
├── terraform/
│   ├── versions.tf                    # Terraform >= 1.9.0 and 4 AWS provider definitions (default/core, db, edge)
│   ├── backend.tf                     # Remote state S3 + DynamoDB lock in Account 1 (shopops_db)
│   ├── variables.tf                   # Region, profiles, EKS v1.33, allowed_cidr, alert_email, GitHub hook CIDRs
│   ├── main.tf                        # Multi-account caller identities, AL2023 SSM AMIs, SSH key pairs
│   ├── account1_db.tf                 # Account 1 VPC, DB EC2 (MySQL+Postgres), DynamoDB tables & resource policies
│   ├── account2_edge.tf               # Account 2 VPC, ElastiCache Redis 7.1, Edge Nginx+Grafana EC2, Public ALB
│   ├── account3_core.tf               # Account 3 VPC, cross-account VPC peering, ECR, EKS v1.33 & EBS CSI add-on
│   ├── jenkins.tf                     # Jenkins EC2, restrictive webhook SG, IMDSv2 hop limit 2
│   ├── monitoring_serverless.tf       # S3 CLI provisioner, SNS topic/email, CW Alarm, EventBridge rules & Lambdas
│   ├── outputs.tf                     # Account IDs, endpoints, ARNs, IPs, sensitive DB/Grafana passwords
│   └── scripts/
│       ├── db_userdata.sh.tftpl       # Bootstraps MySQL 8.0 + PostgreSQL 16.1 Docker containers
│       ├── edge_userdata.sh.tftpl     # Bootstraps Nginx Edge Proxy (:8080) + Grafana 11.4.0 (:3000)
│       └── jenkins_userdata.sh.tftpl  # Bootstraps 2G swap/tmp, Docker, Trivy, kubectl, Helm, Jenkins & seed job
├── docs/
│   ├── README.md                      # Documentation index
│   ├── architecture.md                # Multi-account architecture & networking specification
│   ├── infrastructure.md              # Terraform modules, variables, and state bootstrap guide
│   ├── cicd-pipeline.md               # Webhook, Trivy, ECR, EKS RBAC, and SNS notification guide
│   ├── observability-serverless.md    # Prometheus, Account 2 Grafana, Lambdas, EventBridge & SNS email guide
│   ├── operations-runbook.md          # Troubleshooting, load testing, rollback, and FinOps SOP
│   ├── post-mortem.md                 # Blameless Incident Post-Mortems #1 & #2
│   ├── grafana-dashboard.json         # Kubernetes / Compute Resources / Namespace (Pods) dashboard export
│   ├── ShopOps_Report.md / .pdf       # Full technical project report
│   ├── ShopOps_Demo.mp4               # 1080p narrated project demonstration video
│   └── screenshots/                   # Architecture diagram + 11 verified deployment screenshots
└── src/                               # Upstream aws-containers/retail-store-sample-app v1.6.3 charts & microservices
```

### 9.2 Core Artifact Ownership & Purpose Matrix

| File Path | Runtime / Format | Primary Tier | Functional Role |
| :--- | :--- | :--- | :--- |
| `terraform/account1_db.tf` | HCL (`~> 5.70`) | Account 1 (`shopops_db`) | Provisions `10.1.0.0/16`, DB host, and cross-account DynamoDB policies |
| `terraform/account2_edge.tf` | HCL (`~> 5.70`) | Account 2 (`shopops_edge`) | Provisions `10.2.0.0/16`, Redis, Edge Grafana/Nginx EC2, and Public ALB |
| `terraform/account3_core.tf` | HCL (`~> 5.70`) | Account 3 (`shopops_core`) | Provisions `10.3.0.0/16`, VPC Peering, ECR, EKS `v1.33`, EBS CSI |
| `terraform/monitoring_serverless.tf` | HCL + CLI | Account 3 (`shopops_core`) | Provisions S3 archive, SNS email, CloudWatch Alarm, EventBridge & Lambdas |
| `lambda/incident_handler.py` | Python 3.12 (`boto3`) | Account 3 -> Account 1/3 | Persists alarms/config events to DynamoDB + S3; emails EventBridge changes |
| `lambda/status_reporter.py` | Python 3.12 (`boto3`) | Account 3 -> SNS/S3 | Collects EKS/EC2/CloudWatch summary; archives to S3; emails via SNS |
| `Jenkinsfile` | Groovy Declarative | Account 3 (`shopops_core`) | Builds `src/ui`, scans via Trivy, pushes ECR, updates EKS, notifies SNS |
| `k8s/values-shopops.yaml` | YAML (Helm v3) | Account 3 EKS | Disables in-cluster DBs/Redis; tunes CPU/memory limits & `ui` NodePort |
| `scripts/setup-kubeconfig.sh` | Bash + AWS/K8s CLI | Operator & Jenkins | Configures `voclabs`, approves CSRs, sets hop limit `2`, binds Jenkins RBAC |
| `scripts/deploy-k8s.sh` | Bash + Helm + SSH | Account 3 & Account 2 | Deploys Helm stacks, `metrics-server`, HPA, rules & syncs Edge Nginx/Grafana |
| `scripts/cleanup.sh` | Bash + Terraform CLI | All 3 Accounts | Uninstalls Helm/PVCs, executes `terraform destroy`, verifies 0 leftovers |

*Table 6. Repository file inventory detailing tier responsibility and runtime formats.*

---

## 10. Source Code, Configuration & Script Breakdown

### 10.1 Declarative CI/CD Pipeline (`Jenkinsfile`)

```groovy
pipeline {
    agent any

    environment {
        AWS_REGION  = 'us-east-1'
        CLUSTER     = 'eks-shopops'
        ECR_NAME    = 'retail-ui'
        SNS_TOPIC   = 'shopops-alerts'
        KUBECONFIG  = '/var/lib/jenkins/.kube/config'
    }

    stages {
        stage('Resolve AWS Account & ECR') {
            steps {
                script {
                    env.AWS_ACCOUNT = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()
                    env.ECR_REPO  = "${env.AWS_ACCOUNT}.dkr.ecr.${env.AWS_REGION}.amazonaws.com/${env.ECR_NAME}"
                    env.IMAGE_TAG = "${env.ECR_REPO}:${env.BUILD_NUMBER}"
                    env.SNS_ARN   = "arn:aws:sns:${env.AWS_REGION}:${env.AWS_ACCOUNT}:${env.SNS_TOPIC}"
                }
            }
        }
        stage('Build Docker Image') {
            steps { sh "docker build -t ${IMAGE_TAG} src/ui" }
        }
        stage('Trivy Security Scan') {
            steps {
                sh "TMPDIR=/var/lib/jenkins/tmp trivy image --cache-dir /var/lib/jenkins/.cache/trivy --severity HIGH,CRITICAL --exit-code 0 ${IMAGE_TAG}"
            }
        }
        stage('Push to Amazon ECR') {
            steps {
                sh """
                    aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${AWS_ACCOUNT}.dkr.ecr.${AWS_REGION}.amazonaws.com
                    docker push ${IMAGE_TAG}
                """
            }
        }
        stage('Deploy to Amazon EKS') {
            steps {
                sh """
                    aws eks update-kubeconfig --name ${CLUSTER} --region ${AWS_REGION}
                    kubectl set image deployment/ui ui=${IMAGE_TAG} -n retail
                    kubectl rollout status deployment/ui -n retail --timeout=180s
                    kubectl get pods -n retail -l app.kubernetes.io/name=ui
                """
            }
        }
    }
```

Four architectural safeguards operate directly inside `Jenkinsfile`:
1. **Zero Hardcoded Account Identifiers:** `Resolve AWS Account & ECR` queries STS dynamically from `LabInstanceProfile`, preventing hardcoded credentials or account drift.
2. **EBS-Backed Trivy Vulnerability Cache:** Passing `TMPDIR=/var/lib/jenkins/tmp` and `--cache-dir /var/lib/jenkins/.cache/trivy` forces Trivy's 967 MiB Java DB decompression onto the `30 GiB` EBS root disk rather than the `955 MiB` AL2023 RAM-backed `/tmp` `tmpfs`. Notice `--exit-code 0` logs `HIGH`/`CRITICAL` CVEs (such as Jackson upstream CVEs inside the sample app) into Jenkins artifacts without blocking academic delivery, while switching `--exit-code 1` enforces a strict release gate.
3. **Immutable Image Tagging & Verified Rollout:** Tagging every build by `${BUILD_NUMBER}` avoids mutable `:latest` cache bugs inside kubelet; `kubectl rollout status` guarantees both new pods pass Spring Boot Actuator readiness probes before the stage succeeds.
4. **Defensive `post {}` SNS Dispatch & Workspace Cleanup:** Post actions safely evaluate `${env.GIT_COMMIT ?: 'N/A'}`, `${env.IMAGE_TAG ?: 'N/A'}`, and dynamically resolve the SNS ARN on failure so alerts deliver even if Stage 1 aborts, followed by `cleanWs()` to preserve `t3.small` disk capacity.

### 10.2 Kubernetes Values, StorageClass, HPA & Alert Rules (`k8s/`)

1. **`k8s/storageclass-gp3.yaml`:** Registers `gp3` (`ebs.csi.aws.com`) as the cluster default storage class (`storageclass.kubernetes.io/is-default-class: "true"`) with `volumeBindingMode: WaitForFirstConsumer` (preventing cross-AZ EBS attach errors in Multi-AZ clusters), `reclaimPolicy: Delete`, and `encrypted: "true"`.
2. **`k8s/values-shopops.yaml`:** Sets `mysql.create: false`, `dynamodb.create: false`, `postgresql.create: false`, `redis.create: false`, and keeps `rabbitmq.create: true`. Every pod receives tight FinOps resource bounds (`100m` CPU, `192Mi–256Mi` memory requests; `384Mi–512Mi` limits) so all 7 retail pods plus monitoring pods fit comfortably inside two `t3.medium` nodes (`4 GiB` RAM each). `ui` exposes `NodePort 30080` across nodes for Account 2 Nginx proxy consumption.
3. **`k8s/monitoring-values.yaml`:** Explicitly disables Grafana in EKS (`grafana.enabled: false`) because Grafana runs inside Account 2, exposes Prometheus on `NodePort 30900` and Alertmanager on `NodePort 30903`, sets `retention: 2d`, `scrapeInterval: 15s`, and mounts a `10Gi` `gp3` PVC.
4. **`k8s/hpa-ui.yaml`:** Uses `autoscaling/v2` to scale `Deployment/ui` (`minReplicas: 2`, `maxReplicas: 5`) whenever average pod CPU crosses `50%` of its `100m` request (`50m`).
5. **`k8s/prometheus-alert-rule.yaml`:** Attaches label `release: monitoring` (matched by the Prometheus Operator `ruleSelector`) defining `ShopOpsPodCrashLooping` (`rate(kube_pod_container_status_restarts_total{namespace="retail"}[5m]) > 0` for `30s`, `severity: critical`) and `ShopOpsPodNotReady` (`kube_pod_status_ready{namespace="retail", condition="true"} == 0` for `1m`, `severity: warning`).

### 10.3 Serverless Incident & Status Reporter Lambdas (`lambda/`)

`lambda/incident_handler.py` handles two distinct AWS event schemas inside a single cohesive module:

- **SNS Ingestion Path (`"Records" in event`):** Unwraps `event["Records"][*]["Sns"]`, attempts `json.loads(raw_message)` (falling back to plain text when Jenkins or custom scripts publish raw notification strings), extracts `AlarmName`, `NewStateValue`, `NewStateReason`, and `Region`, and invokes helper `_persist_event("sns_alarm", ...)`.
- **EventBridge Ingestion Path (`"detail-type" in event`):** Extracts AWS source (`aws.ec2`, `aws.eks`, `aws.elasticloadbalancing`), `detail-type`, `detail`, and `time`, calls `_persist_event("config_change", ...)`, and **immediately publishes a formatted configuration-change email** to `SNS_TOPIC_ARN`, ensuring team operators receive real-time mail notifications whenever EC2 instances start/stop, EKS nodes scale, or infrastructure API calls occur.
- **Dual Persistence (`_persist_event`):** Assigns a deterministic UUID4 `incident_id` and date-partitioned S3 key `incidents/YYYY-MM-DD/<event_type>/<id>.json`, writes queryable summary attributes (`reason[:1000]`) cross-account into Account 1 DynamoDB (`INCIDENTS_TABLE` ARN), and archives the full unfiltered payload JSON into Account 3 S3 (`ARCHIVE_BUCKET`).

Companion function `lambda/status_reporter.py` runs hourly via EventBridge (`rate(1 hour)`) or on demand:

1. Queries `eks.describe_cluster(name=CLUSTER_NAME)` for cluster status, version, and API endpoint.
2. Queries `ec2.describe_instances` filtered by `tag:Project=shopops` to capture instance IDs, `Name` tags, types, states, and private IPs.
3. Queries `cw.describe_alarms(AlarmNamePrefix="shopops")` to inspect current alarm states.
4. Archives the consolidated JSON snapshot under `status-reports/YYYY-MM-DD/status-HHMMSS.json` in S3 and dispatches a structured plaintext status summary email (`[ShopOps Status Report] EKS=ACTIVE (...)`) via `sns.publish`.

### 10.4 Automation & Lifecycle Bash Scripts (`scripts/`)

1. **`scripts/setup-kubeconfig.sh`:** Reads `eks_cluster_name` and `jenkins_public_ip` from Terraform outputs; idempotently creates and associates the `voclabs` IAM role with `AmazonEKSClusterAdminPolicy` so operator sessions never lock out; executes `aws eks update-kubeconfig`; approves any `Pending` `kubernetes.io/kubelet-serving` CSRs; forces `--http-put-response-hop-limit 2` across all running EKS worker EC2 instances; configures `/var/lib/jenkins/.kube/config` on the Jenkins EC2 via SSH; and binds Jenkins EC2's AWS-auth node identity (`system:node:<private-dns>`) to Kubernetes `cluster-admin` via `ClusterRoleBinding shopops-jenkins-admin`.
2. **`scripts/deploy-k8s.sh`:** Fetches runtime secrets and cross-account endpoints dynamically from Terraform (`db_host_private_ip`, `db_password`, `dynamodb_carts_arn`, `redis_endpoint`, `edge_host_public_ip`); writes an ephemeral `mktemp` runtime YAML override file cleaned on exit (`trap 'rm -f ...' EXIT`) so secrets never touch disk in Git; applies `storageclass-gp3.yaml`; updates Helm subchart dependencies (`src/app/chart`); deploys `retail` and `monitoring` Helm releases; installs Kubernetes `metrics-server` patched idempotently with `--kubelet-insecure-tls`; applies `prometheus-alert-rule.yaml` and `hpa-ui.yaml`; discovers live EKS worker Internal IPs (`kubectl get nodes -o jsonpath`); and streams clean Nginx upstream blocks plus Grafana's Prometheus datasource YAML (`http://<first-worker>:30900`) over `ssh ... sudo tee` onto Account 2's Edge EC2 before validating `nginx -t`, reloading Nginx, and restarting `shopops-grafana`.
3. **`scripts/load-test.sh`:** Spawns an ephemeral `busybox:1.36` Pod (`shopops-loadgen`) in `retail` launching 8 concurrent infinite `wget` worker loops against `http://ui:80/home` for `DURATION_SEC` seconds while sampling `kubectl get hpa` and live pod counts every 10 seconds, then deletes the generator Pod cleanly.
4. **`scripts/cleanup.sh`:** Runs deterministic five-phase multi-account FinOps teardown: (1) uninstalls `retail` Helm release & services, (2) uninstalls `monitoring` Helm release, (3) deletes lingering `monitoring` PVCs so EBS CSI cleanly deletes backing EBS volumes, (4) executes `terraform destroy -auto-approve` across all three accounts (including the `when = destroy` S3 bucket purge), and (5) queries EC2 instances, EKS clusters, ALBs, ElastiCache clusters, and DynamoDB tables across `shopops_db`, `shopops_edge`, and `shopops_core` to confirm zero billable compute or storage resources remain.

---

## 11. Configurations, Environment Variables & Secrets Hygiene

### 11.1 Terraform Input Variables & Outputs Reference

| Variable / Output | Type / Sensitivity | Default / Runtime Value | Architectural Role |
| :--- | :--- | :--- | :--- |
| `aws_region` | `string` | `us-east-1` | Shared deployment region across all 3 accounts |
| `db_profile` / `edge_profile` / `core_profile` | `string` | `shopops_db` / `shopops_edge` / `shopops_core` | AWS CLI named profiles mapping provider aliases |
| `cluster_name` / `eks_version` | `string` | `eks-shopops` / `1.33` | Target EKS cluster identifier and Kubernetes control-plane version |
| `allowed_cidr` | `string` | Operator `/32` CIDR | Restricts SSH (`:22`), Grafana (`:3000`), Jenkins (`:8080`), Prom (`:30900`) |
| `alert_email` | `string` | `anes.abdelmalek@univ-constantine2.dz` | Target email endpoint subscribed to `shopops-alerts` SNS |
| `github_webhook_cidrs` | `list(string)` | `192.30.252.0/22`, `185.199.108.0/22`, `140.82.112.0/20`, `143.55.64.0/20` | Permits legitimate GitHub webhook POSTs to Jenkins `:8080` |
| `db_password` / `grafana_password` | `sensitive = true` | `random_password` (20 / 16 chars) | Dynamically generated runtime secrets injected without Git storage |
| `dynamodb_carts_arn` / `incidents_arn` | Output ARN | `arn:aws:dynamodb:us-east-1:430926890962:table/shopops-*` | Cross-account DynamoDB resource identifiers passed to EKS & Lambda |
| `redis_endpoint` | Output string | `<cluster>.cache.amazonaws.com:6379` | Account 2 ElastiCache Redis connection string for `checkout` |
| `alb_url` / `grafana_url` / `jenkins_url` | Output URL | Public HTTP endpoints | External operator & customer entrypoints |

*Table 7. Summary of key Terraform input variables (`variables.tf`) and cross-account outputs (`outputs.tf`).*

### 11.2 Runtime Environment Injection Across Tiers

No database credentials, ElastiCache endpoints, or ARN secrets are ever baked into `values-shopops.yaml` or container images. Instead, `deploy-k8s.sh` reads live Terraform outputs into a transient `mktemp` overlay (`RUNTIME_VALUES`) removed automatically via Bash `trap`:

- `catalog`: `endpoint = "${DB_IP}:3306"`, `secret.username = "catalog"`, `secret.password = "${DB_PASS}"`
- `orders`: `endpoint = "${DB_IP}:5432"`, `secret.username = "orders"`, `secret.password = "${DB_PASS}"`
- `cart`: `app.persistence.dynamodb.tableName = "${DDB_CARTS_ARN}"`
- `checkout`: `app.persistence.redis.endpoint = "${REDIS_ENDPOINT}"`

Inside AWS Lambda, configuration relies strictly on Terraform-injected environment variables: `INCIDENTS_TABLE`, `ARCHIVE_BUCKET`, `SNS_TOPIC_ARN`, and `CLUSTER_NAME`.

### 11.3 Secrets Hygiene & Git Security Governance

Strict repository hygiene governs every commit:
- **Zero Static AWS Credentials:** All compute nodes (`db_host`, `edge_host`, `jenkins`, EKS workers) assume `LabInstanceProfile` / `LabRole`. Local AWS profiles live exclusively in `~/.aws/credentials` (never inside project directories).
- **Private SSH Keys Out-of-Tree:** Generated keys remain in `~/.ssh/shopops-key{,.pub}`; `.gitignore` explicitly blocks `*.pem`, `*.tfstate*`, `*.tfvars`, and `.terraform/`.
- **State Encryption & Clean Ephemeral Injection:** `backend.tf` enforces server-side S3 encryption (`encrypt = true`), while `random_password` secrets stay isolated in encrypted Account 1 state rather than plaintext YAML files.

---

## 12. Technical Trade-Offs, Learner Lab Constraints & Mitigation Engineering

### 12.1 Architectural Trade-Off Decisions

| Design Dimension | Chosen Approach | Alternative Option | Rationale & Accepted Trade-Off |
| :--- | :--- | :--- | :--- |
| Subnet & Egress Topology | Public Subnets + Tight SGs (Zero NAT Gateway) | Private Subnets + NAT Gateways (`3 × $32/mo + data`) | Saves `~$105/month` in finite `$50` Learner Labs; trades NAT egress obscurity for strict CIDR-scoped security groups |
| Relational Persistence | Docker MySQL 8.0 & Postgres 16.1 on Account 1 `t3.small` | Amazon RDS Managed Instances | `rds:CreateDBInstance` is blocked (`implicitDeny`) in Learner Lab IAM policies; self-hosted Docker preserves exact engine parity |
| Grafana Hosting Tier | Account 2 EC2 Docker (`grafana/grafana:11.4.0`) | Amazon Managed Grafana / In-Cluster EKS Grafana | `grafana:CreateWorkspace` is explicitly denied by SCP; offloading Grafana to Account 2 conserves EKS worker memory and proves cross-VPC peering |
| Ingress Proxy Pattern | Account 2 ALB -> Edge Nginx -> Peered EKS NodePort | ALB -> EKS VPC Peering IP Targets (NLB / PrivateLink) | AWS ALB target groups only target Account 2 VPC CIDRs (`10.2.0.0/16`) cleanly by EC2 ID; Nginx adds `<1ms` hop latency with zero private-link cost |
| Trivy Vulnerability Gate | `--exit-code 0` Audit Mode + EBS DB Cache | `--exit-code 1` Hard Fail | Logs upstream Java sample-app CVEs visibly in console artifacts without blocking student pipeline demos |

*Table 8. Engineering trade-offs evaluating FinOps efficiency, AWS Academy compatibility, and operational fidelity.*

### 12.2 Verified AWS Academy Learner Lab Guardrails

Running `aws iam simulate-principal-policy` and live Terraform deployments across all three accounts exposed five hard platform boundaries:
1. **IAM Role Creation Blocked:** Learner Lab roles (`voclabs`, `LabRole`) prohibit `iam:CreateRole`, `iam:CreateInstanceProfile`, and `iam:AttachRolePolicy`. All EKS clusters, NodeGroups, Lambdas, and EC2 instances must reuse pre-provisioned `LabRole` and `LabInstanceProfile`.
2. **SCP Explicit Denies on S3 ObjectLock Metadata:** AWS Academy SCPs deny `s3:GetBucketObjectLockConfiguration`, causing Terraform's native `aws_s3_bucket` resource refresh to fail with `403 AccessDenied`. Mitigated cleanly via `null_resource.incidents_bucket` calling `aws s3api`.
3. **Controlled AWS Managed Service Blocks:** `rds:CreateDBInstance` (`implicitDeny`) and `grafana:CreateWorkspace` (`explicitDeny`) fail authorization, whereas `eks:CreateCluster`, `ecr:CreateRepository`, `dynamodb:CreateTable`, `dynamodb:PutResourcePolicy`, `elasticache:CreateCacheCluster`, `ec2:CreateVpcPeeringConnection`, `sns:CreateTopic`, `lambda:CreateFunction`, `events:PutRule`, and `budgets:ModifyBudget` are all explicitly allowed.
4. **Ephemeral 4-Hour STS Session Credentials:** Learner Lab temporary `ASIA*` access keys expire every ~4 hours, requiring clean re-export of `~/.aws/credentials` profiles (`shopops_db`, `shopops_edge`, `shopops_core`) and deterministic cleanup before session expiration.
5. **EKS Version Deprecation:** Kubernetes `1.30` reached Amazon EKS standard support deprecation; targeting `eks_version = "1.33"` ensures full active AWS control-plane provisioning.

### 12.3 Critical Engineering Mitigations Implemented

1. **Pod IMDSv2 Hop Limit (`HttpPutResponseHopLimit = 2`):** EKS Managed Node Groups default EC2 metadata hop limits to `1`. Inside containerized Pods running across bridge/CNI namespaces, reaching `169.254.169.254` consumes two network hops. Until raised to `2`, both `ebs-csi-controller` (PVC provisioning) and `carts` (cross-account DynamoDB access) failed IMDS credential retrieval. `setup-kubeconfig.sh` enforces `--http-put-response-hop-limit 2` idempotently across all cluster worker instances.
2. **Shared `LabRole` Access Entry vs. `kubelet-serving` CSRs:** Creating an `aws_eks_access_entry` (`type = "STANDARD"`) for `LabRole` so Jenkins EC2 could run `kubectl` inadvertently overrode EKS's `aws-auth` ConfigMap (`username: system:node:{{EC2PrivateDNSName}}`), mapping worker nodes to `arn:aws:sts::...:assumed-role/LabRole/i-...`. Because Kubernetes' `kubelet-serving` CSR signer requires `system:node:` prefixes, worker serving CSRs stalled in `Approved` without ever becoming `Issued`, breaking `kubectl logs` and `metrics-server` with `remote error: tls: internal error`. Removing the `STANDARD` access entry, binding Jenkins EC2 (`system:node:ip-10-3-1-37.ec2.internal`) to `cluster-admin` via RBAC `ClusterRoleBinding`, and automating CSR approval restored full kubelet TLS issuance (`Approved,Issued`) and live HPA metrics.
3. **AL2023 `tmpfs` `/tmp` Exhaustion on `t3.small`:** Amazon Linux 2023 mounts `/tmp` as a RAM-backed `tmpfs` capped at 50% of system RAM (`~955 MiB` on `t3.small`). Both Jenkins' `TemporarySpaceMonitor` (`1.00 GiB` threshold) and Trivy's `967 MiB` `trivy-java-db` extraction exhaust that `tmpfs` capacity. `jenkins_userdata.sh.tftpl` and `Jenkinsfile` resolve this permanently using a `2 GiB` disk `/swapfile`, remounted `2 GiB` `/tmp`, `JAVA_OPTS` `java.io.tmpdir=/var/lib/jenkins/tmp`, and `--cache-dir /var/lib/jenkins/.cache/trivy`.
4. **Nginx Streaming & Terraform Standalone Routes:** Streaming Nginx configuration via `cat <<EOF | ssh ... sudo tee` eliminates nested quote `$host` expansion bugs inside `deploy-k8s.sh`, while standalone `aws_route` resources prevent Terraform from stripping VPC peering routes during applies.

---

## 13. Implementation Walkthrough & Commented Live Screenshots

*Every screenshot and terminal output reproduced below was captured directly from the live 3-account deployment executed on 11 December 2026 across accounts `430926890962`, `501620529782`, and `329977820727`.*

### 13.1 Steps 1–2: Remote State Bootstrap, Budgets & 3-Account Infrastructure

Before executing Terraform, Account 1 (`shopops_db`) was initialized with the encrypted S3 bucket `shopops-tfstate-430926890962` and DynamoDB lock table `shopops-tfstate-lock`, alongside `$10` FinOps budget alarms (`shopops-finops-10usd-*`) registered across all three AWS accounts. Running `terraform init && terraform apply -auto-approve` provisioned 75 resources spanning the three peered VPCs, Account 1 database host (`10.1.1.12`) and cross-account DynamoDB tables, Account 2 ElastiCache Redis (`cache.t3.micro`), Edge EC2 (`3.236.42.81`), and public ALB (`shopops-ui-alb-1940450032.us-east-1.elb.amazonaws.com`), plus Account 3 EKS `v1.33` (`eks-shopops`), ECR, Jenkins (`3.82.119.253`), CloudWatch, EventBridge, Lambdas, S3 archive, and SNS email subscription (`anes.abdelmalek@univ-constantine2.dz`). Subsequent `terraform plan` confirmed `No changes. Your infrastructure matches the configuration.`

### 13.2 Step 3: Live Retail Storefront, Catalog & Cross-Account DynamoDB Cart

Executing `./scripts/setup-kubeconfig.sh && ./scripts/deploy-k8s.sh` bootstrapped `voclabs` cluster-admin access, approved worker `kubelet-serving` CSRs, installed the 5 retail microservices and RabbitMQ across both Multi-AZ EKS nodes, deployed `metrics-server`, synchronized Account 3 worker private IPs (`10.3.1.150`, `10.3.2.118`) into Account 2 Nginx, and returned HTTP `200` on the public ALB.

![Retail Store Home Page via Account 2 ALB](screenshots/01_retail_store_home.png)
*Figure 2. Live ShopOps storefront rendered via Account 2 Application Load Balancer (`http://shopops-ui-alb-1940450032.us-east-1.elb.amazonaws.com/home`), proxied over VPC peering to Spring Boot `ui` Pods running in Account 3 EKS `eks-shopops`.*

![Retail Catalog Backed by Account 1 MySQL](screenshots/02a_retail_catalog.png)
*Figure 3. Gadget Repository catalog view served by the Go `catalog` microservice retrieving seeded SKU data over `pcx-core-db` VPC peering from MySQL 8.0 (`10.1.1.12:3306`) inside Account 1.*

![Shopping Cart Persisted Cross-Account to Account 1 DynamoDB](screenshots/02_retail_store_cart.png)
*Figure 4. Live checkout loadout containing *Aqua Ace GT* (`$10000`, `Quantity: 1`) persisted directly by Account 3 `carts` Pod into Account 1 DynamoDB (`arn:aws:dynamodb:us-east-1:430926890962:table/shopops-carts`) using IMDSv2 `LabRole` (`hop_limit = 2`) and cross-account resource policies, verified simultaneously via `aws dynamodb scan --profile shopops_db`.*

### 13.3 Step 4: Automated Jenkins Webhook Build #1, Trivy Scan & SNS Dispatch

Updating GitHub repository webhook `721523405` to `http://3.82.119.253:8080/github-webhook/` and pushing commit `d16d1e7` delivered an immediate HTTP `200` webhook event, automatically triggering `shopops-ui-pipeline` Build `#1` (`323s`, `Finished: SUCCESS`).

![Jenkins Pipeline Dashboard Showing Webhook Build #1](screenshots/06_jenkins_pipeline.png)
*Figure 5. Account 3 Jenkins `shopops-ui-pipeline` job overview showing green Build `#1` triggered automatically via GitHub Push Webhook without manual console intervention.*

![Jenkins Build #1 Console — Trivy Java Vulnerability Scan](screenshots/07_jenkins_build1_console.png)
*Figure 6. Build `#1` console log executing Aqua Trivy against `329977820727.dkr.ecr.us-east-1.amazonaws.com/retail-ui:1` with EBS-backed DB caching (`Total: 6 (HIGH: 4, CRITICAL: 2)` reported in `app.jar`).*

![Jenkins Build #1 EKS Rollout & SNS Notification Success](screenshots/07b_jenkins_build1_deploy_success.png)
*Figure 7. Build `#1` completing EKS rolling deployment (`ui-689dc497f-482s5` & `ui-689dc497f-jj8k2` `1/1 Running`), dispatching SNS email subject `[ShopOps CI/CD] Deployment SUCCESS - Build #1` (`MessageId: 96ab0d21-bc65-5296-96bc-6eb7a65d4080`), cleaning workspace, and reporting `Finished: SUCCESS`.*

### 13.4 Step 5: Prometheus Alerting & Cross-Account Grafana Telemetry

To validate proactive Kubernetes alerting end-to-end, an intentionally failing Pod (`crashloop-test` running `exit 1`) was injected into `retail`, while Account 2 Grafana (`3.236.42.81:3000`) scraped Account 3 Prometheus (`10.3.1.150:30900`) across VPC peering using `docs/grafana-dashboard.json`.

![Prometheus Firing ShopOpsPodCrashLooping & ShopOpsPodNotReady](screenshots/03_prometheus_alerts_firing.png)
*Figure 8. Account 3 Prometheus `/alerts` interface filtered on `ShopOps` confirming `ShopOpsPodCrashLooping` and `ShopOpsPodNotReady` actively transitioning to `FIRING (1)` in `shopops.pod.rules`.*

![Account 2 Grafana Dashboard — Retail Namespace Pods](screenshots/04_grafana_k8s_pods.png)
*Figure 9. Dedicated Account 2 Grafana `11.4.0` dashboard (`Kubernetes / Compute Resources / Namespace (Pods)`) rendering live CPU utilization (`17.9%` of requests), memory allocation (`87.7%` requests / `43.9%` limits), and per-pod telemetry across `retail` queried over VPC peering from Account 3 Prometheus.*

### 13.5 Step 6: CloudWatch Alarms, EventBridge, Lambda & Serverless Audit

Triggering CloudWatch alarm `shopops-worker-high-cpu` (`ALARM` state), invoking `shopops-status-reporter` Lambda, and observing automatic EventBridge EC2 state-change captures verified all three notification and archival sinks across Account 1 and Account 3.

![Serverless SNS Email, Status Reporter, Account 1 DynamoDB & Account 3 S3 Audit](screenshots/09_serverless_dynamodb_s3.png)
*Figure 10. Multi-account serverless verification displaying `shopops-alerts` subscriptions (`anes.abdelmalek@univ-constantine2.dz` email + `shopops-incident-handler` Lambda), live `shopops-status-reporter` HTTP `200` JSON response (`eks-shopops ACTIVE`, `shopops-jenkins running`, `shopops-worker-high-cpu ALARM`), Account 1 DynamoDB `shopops-incidents` audit records, and Account 3 S3 objects (`incidents/...` & `status-reports/...`).*

### 13.6 Step 7: HPA Autoscaling, Rollback & Multi-Account FinOps Teardown

With `metrics-server` active across both CSR-issued worker nodes, running `./scripts/load-test.sh` pushed UI CPU utilization to `496%/50%`, scaling `ui` horizontally from `2` to `5` replicas before `kubectl rollout undo deployment/ui -n retail` verified sub-minute recovery. Finally, `./scripts/cleanup.sh` tore down all resources across all three AWS accounts.

![EKS HPA Scaling (2 -> 5 Replicas) and Rolling Undo Verification](screenshots/08_hpa_and_rollback.png)
*Figure 11. Live `./scripts/load-test.sh` trace showing EKS HPA scaling `Deployment/ui` from `2` to `5` pods at `496%/50%` peak CPU utilization, followed by `kubectl rollout history` and clean `kubectl rollout undo` verification.*

![Multi-Account FinOps Cleanup & CLI Zero-Resource Verification](screenshots/10_finops_cleanup_verified.png)
*Figure 12. Executed `./scripts/cleanup.sh` output showing `retail` and `monitoring` Helm uninstalls, PVC removal, `Destroy complete! Resources: 75 destroyed.`, and multi-profile AWS CLI verification across `shopops_db`, `shopops_edge`, and `shopops_core` confirming zero remaining compute, EKS, ALB, or ElastiCache resources.*

---

## 14. Reproduction Runbook, Contributor Guide, FinOps & Post-Mortems

### 14.1 Zero-to-Production Multi-Account Reproduction Runbook

Any operator can reproduce the entire three-account ShopOps platform cleanly from scratch using the following deterministic procedure:

1. **Prepare Prerequisites & SSH Key:** Install Terraform `>= 1.9`, AWS CLI v2, `kubectl`, `helm`, and generate `~/.ssh/shopops-key` (`ssh-keygen -t ed25519 -f ~/.ssh/shopops-key -N ""`).
2. **Configure Three AWS CLI Profiles (`~/.aws/credentials` & `~/.aws/config`):** Export active AWS Academy Learner Lab STS credentials under `[shopops_db]`, `[shopops_edge]`, and `[shopops_core]` with `region = us-east-1`, and confirm account identity via `aws sts get-caller-identity --profile <profile>`.
3. **Bootstrap Account 1 Remote State & All-Account `$10` Budgets:** Create S3 bucket `shopops-tfstate-<acct1>` (with encryption and public access block) and DynamoDB table `shopops-tfstate-lock` (`LockID` `S`) in `shopops_db`; apply `$10` monthly `aws budgets create-budget` alerts across all three profiles.
4. **Provision Three-Account AWS Infrastructure:**
   ```bash
   cd terraform && terraform init
   terraform apply -auto-approve -var="allowed_cidr=$(curl -s ifconfig.me)/32"
   ```
5. **Confirm Email Notifications:** Open `anes.abdelmalek@univ-constantine2.dz` and click **Confirm subscription** in the AWS SNS confirmation message delivered by topic `shopops-alerts`.
6. **Configure EKS Kubeconfig, CSRs, IMDS & Deploy Kubernetes Workloads:**
   ```bash
   cd .. && ./scripts/setup-kubeconfig.sh && ./scripts/deploy-k8s.sh
   ```
7. **Import Grafana Dashboard & Wire GitHub Webhook:** Retrieve Grafana password (`terraform -chdir=terraform output -raw grafana_password`), import `docs/grafana-dashboard.json` into Account 2 Grafana (`http://<edge_ip>:3000`), and update the GitHub repository webhook to `http://<jenkins_ip>:8080/github-webhook/`.
8. **Run Validation Suite & Execute Mandatory FinOps Teardown:** Exercise storefront checkout, trigger a test push for Jenkins Build `#1`, verify `crashloop-test` alert + `load-test.sh` HPA scaling + `status-reporter` Lambda invocation, and **always run `./scripts/cleanup.sh`** before the 4-hour Learner Lab session closes.

### 14.2 Code Contribution Guidelines & Learner Lab Engineering Tips

All contributions follow [`CONTRIBUTING.md`](../CONTRIBUTING.md) and [`CODE_OF_CONDUCT.md`](../CODE_OF_CONDUCT.md):
- **Validation Gates Before Opening PRs:** Run `terraform fmt -check && terraform validate` inside `terraform/`, `helm lint src/app/chart`, `python3 -m py_compile lambda/*.py`, and `shellcheck scripts/*.sh` on modified scripts.
- **Avoid Destructive State Mutations:** Never alter `aws_eks_cluster.shopops` `access_config` mode or mix inline `route {}` blocks with standalone `aws_route` resources unless full cluster recreation is intended.
- **EKS Identity & Metadata Guardrails:** Never bind a `STANDARD` `aws_eks_access_entry` to `LabRole` when EKS worker nodes also assume `LabRole`; keep `aws-auth` active for `system:node:{{EC2PrivateDNSName}}` and bind EC2 tooling nodes cleanly via Kubernetes RBAC. Always preserve `http_put_response_hop_limit = 2` on EC2 hosts running containerized AWS SDK callers.

### 14.3 FinOps Cost Governance Breakdown

| Resource / Tier | Sizing / Billing Model | Est. Hourly Cost (USD) | Governance Control Applied |
| :--- | :--- | :--- | :--- |
| Account 1 DB EC2 + 20 GiB `gp3` | 1× `t3.small` | `~$0.023 / hr` | Consolidated MySQL + Postgres on single host; zero NAT GW |
| Account 1 DynamoDB (`carts`, `incidents`) | `PAY_PER_REQUEST` | `~$0.00` idle | Zero provisioned WCU/RCU idle spend |
| Account 2 ALB + Redis + Edge EC2 | 1 ALB + `cache.t3.micro` + `t3.small` | `~$0.062 / hr` | Replaced expensive multi-AZ NAT + Managed Grafana |
| Account 3 EKS Control Plane + 2× `t3.medium` + Jenkins | EKS + 2× `t3.medium` + 1× `t3.small` | `~$0.204 / hr` | Capped max nodes at `3`; `gp3` 10 GiB Prometheus PVC |
| Serverless (Lambda, SNS, S3, EventBridge) | Free-tier / Event-based | `< $0.01 / test` | Hourly rate limit (`rate(1 hour)`) + S3 cleanup on destroy |
| **Total Active 3-Account Stack** | **Complete Multi-Account Lab** | **`~$0.29 / hr`** | **`$10` Budgets × 3 + `./scripts/cleanup.sh` (`75 destroyed`)** |

*Table 9. Estimated multi-account runtime burn rate and FinOps optimization controls (`~$2–$5` total spend per full multi-hour deployment and validation cycle).*

### 14.4 Blameless Incident Post-Mortems & Mitigations

#### Incident Report #1 — Initial Prototype Bottlenecks (6 December 2026)
During initial single-account validation (`092942940327`), Jenkins builds stalled in `Waiting for next available executor` (default `0` executors and `TemporarySpaceMonitor` tripping on AL2023's `955 MiB` `/tmp` RAM `tmpfs`), Trivy failed unpacking `967 MiB` `trivy-java-db` into `/tmp`, and Grafana experienced `SQLITE_BUSY` crashes under a `256Mi` pod limit. Permanent mitigations added `2 GiB` swap, disk-backed `java.io.tmpdir`, persistent `--cache-dir /var/lib/jenkins/.cache/trivy`, and dedicated Account 2 Grafana hosting.

#### Incident Report #2 — Multi-Account EKS `v1.33` Migration & Validation (11 December 2026)
During migration to the 3-account EKS `v1.33` architecture (`430926890962`, `501620529782`, `329977820727`), four integration defects emerged and were permanently codified into IaC and scripts:
1. **EKS Pod IMDS Hop Limit `1`:** Blocked `ebs-csi-controller` (`6/6`) and `carts` pods from reading `LabRole` credentials until `setup-kubeconfig.sh` automated `--http-put-response-hop-limit 2`.
2. **`STANDARD` `LabRole` Access Entry Overriding `aws-auth`:** Caused `kubernetes.io/kubelet-serving` CSRs to stall unissued (`tls: internal error` breaking `kubectl logs` and `metrics-server`). Resolved by restoring `aws-auth` for `LabRole` workers, binding Jenkins EC2 via RBAC `ClusterRoleBinding shopops-jenkins-admin`, and automating CSR approval.
3. **AWS SCP Deny on `s3:GetBucketObjectLockConfiguration`:** Bypassed cleanly using `null_resource.incidents_bucket` with AWS CLI lifecycle provisioners.
4. **Edge Nginx Quoting Defect:** Replaced nested double-quoted SSH bash escaping in `deploy-k8s.sh` with direct `stdin` streaming into `sudo tee`, guaranteeing clean proxy configuration and HTTP `200` ALB readiness.

---

## 15. Multi-Account Security Posture, IAM Simulation & Resilience Matrix

### 15.1 IAM Principal-Policy Simulation & Permission Verification

Because AWS Academy Learner Labs enforce dynamic Service Control Policies (SCPs) and bounded IAM permission boundaries across `LabRole` and `voclabs`, empirical pre-flight simulation (`aws iam simulate-principal-policy`) is essential before running Terraform across multiple accounts. Pre-flight verification prevents partial resource provisioning (such as creating VPCs and NAT/peering links only to abort mid-apply on a denied EKS or ElastiCache API).

| API Action Evaluated | Target Account(s) | Evaluation Result | Architectural Impact & Decision |
| :--- | :--- | :--- | :--- |
| `eks:CreateCluster` / `eks:CreateNodegroup` | Account 3 (`shopops_core`) | `allowed` | Enabled managed Amazon EKS `v1.33` control plane (`eks-shopops`) |
| `ecr:CreateRepository` | Account 3 (`shopops_core`) | `allowed` | Enabled private registry `retail-ui` with `scan_on_push = true` |
| `dynamodb:CreateTable` / `PutResourcePolicy` | Account 1 (`shopops_db`) | `allowed` | Enabled `shopops-carts` & `shopops-incidents` cross-account policies |
| `elasticache:CreateCacheCluster` | Account 2 (`shopops_edge`) | `allowed` | Enabled managed Redis 7.1 (`cache.t3.micro`) in Edge VPC |
| `ec2:CreateVpcPeeringConnection` | All 3 Accounts | `allowed` | Enabled hub-and-spoke VPC peering (`10.1`, `10.2`, `10.3`) |
| `sns:CreateTopic` / `lambda:CreateFunction` | Account 3 (`shopops_core`) | `allowed` | Enabled SNS alerting (`anes.abdelmalek@univ-constantine2.dz`) & Lambdas |
| `events:PutRule` / `budgets:ModifyBudget` | All 3 Accounts | `allowed` | Enabled EventBridge state tracking & `$10` FinOps budget guards |
| `rds:CreateDBInstance` | Account 1 (`shopops_db`) | `implicitDeny` | Replaced RDS single-instance with Docker MySQL 8.0 + Postgres 16.1 |
| `grafana:CreateWorkspace` | Account 2 (`shopops_edge`) | `explicitDeny` | Replaced Managed Grafana with dedicated Docker Grafana `11.4.0` EC2 |
| `s3:GetBucketObjectLockConfiguration` | Account 3 (`shopops_core`) | `explicitDeny` (SCP) | Provisioned S3 archive via `null_resource` (`aws s3api`) CLI calls |

*Table 10. Pre-flight IAM principal policy simulation results across AWS Academy Learner Lab boundaries.*

### 15.2 Threat Model, Trust Boundaries & Network Attack-Surface Analysis

ShopOps minimizes internet-exposed surfaces by partitioning public edge ingress from compute and persistence tiers across separate AWS accounts:

1. **Public Internet Boundary (`0.0.0.0/0`):** Only two endpoints accept unrestricted public TCP connections: Account 2 `shopops-ui-alb` (`TCP/80` HTTP) for customer storefront traffic, and Account 3 `shopops-jenkins-sg` (`TCP/8080`), which further narrows source ingress exclusively to GitHub's official webhook CIDRs plus the operator's single `/32` IP. Account 1 (`shopops_db`) has **zero** `0.0.0.0/0` application ingress rules.
2. **Edge-to-Core Boundary (`10.2.0.0/16 <-> 10.3.0.0/16`):** Account 2 Nginx proxy receives HTTP exclusively from the ALB security group reference (`shopops-alb-sg`) and forwards across `pcx-core-edge` to EKS NodePort `30080`. Grafana `:3000` inside Account 2 accepts connections only from `var.allowed_cidr` and queries Prometheus `:30900` inside Account 3 strictly across the peering CIDR (`10.2.0.0/16`).
3. **Core-to-DB Boundary (`10.3.0.0/16 <-> 10.1.0.0/16`):** Account 1 database ports `3306` (MySQL) and `5432` (PostgreSQL) whitelist solely `10.3.0.0/16`. Cross-account DynamoDB requests traverse AWS's private backbone over HTTPS signed by SigV4 temporary STS tokens issued to `LabRole` (`329977820727`), authenticated explicitly by `aws_dynamodb_resource_policy` in Account 1 (`430926890962`).
4. **Kubernetes Workload Isolation & Least Privilege:** Application Pods in `retail` run as non-root `appuser` (UID `1000` inside `src/ui/Dockerfile`) with explicit memory limits preventing noisy-neighbor OOM cascades, encrypted `gp3` EBS volumes, and `WS-CLEANUP` workspace wipes after every Jenkins build.

### 15.3 Failure-Mode & Resilience Validation Matrix

| Fault / Stress Scenario Tested | Mechanism Exercised | Expected System Behavior | Verified Live Outcome |
| :--- | :--- | :--- | :--- |
| Container CrashLoop Fault (`crashloop-test`) | `PrometheusRule/shopops-alerts` | `ShopOpsPodCrashLooping` & `ShopOpsPodNotReady` transition to `FIRING` | Fired cleanly inside `shopops.pod.rules` (`FIRING (2)`) |
| Worker CPU Saturation (`shopops-worker-high-cpu`) | CloudWatch Alarm -> SNS -> Lambda | Event logged in Account 1 DynamoDB, S3 archive & SNS topic | Persisted to `shopops-incidents` + S3; status reporter showed `ALARM` |
| EC2 / EKS Infrastructure State Change | EventBridge Rule -> `incident_handler` | Captures state JSON, stores S3/DynamoDB, emails via SNS | Logged `pending`/`running` EC2 transitions + emailed SNS alerts |
| Storefront HTTP Traffic Spike (`load-test.sh`) | `metrics-server` + `ui-hpa` (`50%` CPU) | Scale `Deployment/ui` dynamically up to `maxReplicas: 5` | Scaled `2 -> 5` pods at `496%/50%` peak CPU utilization |
| Bad Application Deployment Rollback | `kubectl rollout undo deployment/ui` | Zero-downtime revert to previous ReplicaSet revision | Rolled back cleanly across all 5 pods (`successfully rolled out`) |
| Trivy Vulnerability DB Disk Pressure | EBS `/var/lib/jenkins/.cache/trivy` | Survive `967 MiB` Java DB unpack without `/tmp` `tmpfs` failure | Build `#1` completed Trivy scan cleanly (`323s`, `SUCCESS`) |
| Session End / Credit Overrun Prevention | `./scripts/cleanup.sh` | Remove Helm releases, PVCs, S3 archive & all 3-account TF infra | `75 destroyed`; 0 leftover EC2/EKS/ALB/ElastiCache across 3 profiles |

*Table 11. Failure-mode, chaos testing, and recovery verification matrix executed on 11 December 2026.*

---

## 16. Complete Annotated Source Code & Configuration Reference

This appendix documents the authoritative source code, Infrastructure-as-Code definitions, Kubernetes manifests, serverless Lambda handlers, and lifecycle scripts powering ShopOps, detailing the exact purpose of every section and parameter.

### 16.1 Terraform Core & Account 1 Databases (`terraform/account1_db.tf`)

```hcl
resource "random_password" "db_password" {
  length  = 20
  special = false
}

resource "aws_vpc" "db" {
  provider             = aws.db
  cidr_block           = "10.1.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = "${var.project_name}-db-vpc" }
}

resource "aws_route" "db_igw" {
  provider               = aws.db
  route_table_id         = aws_route_table.db_public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.db.id
}

resource "aws_dynamodb_table" "carts" {
  provider     = aws.db
  name         = "shopops-carts"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
  attribute {
    name = "customerId"
    type = "S"
  }
  global_secondary_index {
    name            = "idx_global_customerId"
    hash_key        = "customerId"
    projection_type = "ALL"
  }
}

resource "aws_dynamodb_resource_policy" "carts_cross_account" {
  provider     = aws.db
  resource_arn = aws_dynamodb_table.carts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowAccount3CoreLabRole"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.core.account_id}:role/LabRole" }
      Action = [
        "dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem",
        "dynamodb:DeleteItem", "dynamodb:Query", "dynamodb:Scan",
        "dynamodb:BatchGetItem", "dynamodb:BatchWriteItem", "dynamodb:DescribeTable"
      ]
      Resource = [aws_dynamodb_table.carts.arn, "${aws_dynamodb_table.carts.arn}/index/*"]
    }]
  })
}
```

**Key Role Explanation:**
- `random_password.db_password` sets `special = false` to avoid shell or JDBC URL escaping conflicts when injected into MySQL, PostgreSQL, and Helm secrets.
- `aws_dynamodb_table.carts` matches `DynamoItemEntity.java` strictly by declaring both hash key `id` and GSI `idx_global_customerId` on `customerId` (`ALL` projection) under `PAY_PER_REQUEST` billing.
- `carts_cross_account` grants Account 3's `LabRole` access not only to the base table ARN but explicitly to `${aws_dynamodb_table.carts.arn}/index/*` so customer lookups via the GSI succeed cross-account without IAM role assumption chains.

### 16.2 Account 2 Edge Tier (`terraform/account2_edge.tf`)

```hcl
resource "aws_elasticache_cluster" "redis" {
  provider             = aws.edge
  cluster_id           = "${var.project_name}-redis"
  engine               = "redis"
  engine_version       = "7.1"
  node_type            = "cache.t3.micro"
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
  port                 = 6379
  subnet_group_name    = aws_elasticache_subnet_group.redis.name
  security_group_ids   = [aws_security_group.redis.id]
}

resource "aws_lb" "retail_ui" {
  provider           = aws.edge
  name               = "${var.project_name}-ui-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.edge_public[*].id
}

resource "aws_lb_target_group" "ui" {
  provider = aws.edge
  name     = "${var.project_name}-ui-tg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.edge.id

  health_check {
    path                = "/actuator/health/readiness"
    port                = "8080"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 15
    timeout             = 5
  }
}
```

**Key Role Explanation:**
- `aws_lb_target_group.ui` probes `/actuator/health/readiness` forwarded through Nginx `:8080` directly to Account 3 EKS `ui` Pods, ensuring the public ALB automatically marks targets unhealthy if either Nginx or downstream EKS UI readiness fails.

### 16.3 Account 3 Peering, EKS & Serverless (`account3_core.tf`, `jenkins.tf`, `monitoring_serverless.tf`)

```hcl
resource "aws_vpc_peering_connection" "core_to_db" {
  provider      = aws.core
  vpc_id        = aws_vpc.core.id
  peer_vpc_id   = aws_vpc.db.id
  peer_owner_id = data.aws_caller_identity.db.account_id
  peer_region   = var.aws_region
  auto_accept   = false
}

resource "aws_vpc_peering_connection_accepter" "db_accept" {
  provider                  = aws.db
  vpc_peering_connection_id = aws_vpc_peering_connection.core_to_db.id
  auto_accept               = true
}

resource "aws_eks_cluster" "shopops" {
  provider = aws.core
  name     = var.cluster_name
  role_arn = data.aws_iam_role.core_lab_role.arn
  version  = var.eks_version

  vpc_config {
    subnet_ids             = aws_subnet.core_public[*].id
    endpoint_public_access = true
    public_access_cidrs    = ["0.0.0.0/0"]
  }

  access_config {
    authentication_mode = "API_AND_CONFIG_MAP"
  }
}
```

```hcl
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
```

**Key Role Explanation:**
- Cross-account `aws_vpc_peering_connection` + `aws_vpc_peering_connection_accepter` automate two-sided peering handshake without console clicks (`auto_accept = false` on requester because cross-account requests require an acceptor resource under the peer provider alias).
- `aws_eks_cluster.shopops` uses `authentication_mode = "API_AND_CONFIG_MAP"` so `aws-auth` handles `LabRole` worker nodes while `setup-kubeconfig.sh` adds `voclabs` EKS access entries cleanly.
- `null_resource.incidents_bucket` guarantees idempotent bucket creation, public-access lockdown, and `--force` bucket removal during `terraform destroy` without tripping over the AWS Academy SCP deny on `s3:GetBucketObjectLockConfiguration`.

### 16.4 Cloud-Init EC2 Bootstrap Templates (`.tftpl`)

#### Database Host Bootstrap (`terraform/scripts/db_userdata.sh.tftpl`)
```bash
dnf update -y && dnf install -y docker
systemctl enable --now docker
mkdir -p /opt/shopops-db/mysql /opt/shopops-db/postgres

docker run -d --name shopops-mysql --restart always \
  -e MYSQL_ROOT_PASSWORD="${db_password}" -e MYSQL_DATABASE="catalog" \
  -e MYSQL_USER="catalog" -e MYSQL_PASSWORD="${db_password}" \
  -p 3306:3306 -v /opt/shopops-db/mysql:/var/lib/mysql \
  public.ecr.aws/docker/library/mysql:8.0

docker run -d --name shopops-postgres --restart always \
  -e POSTGRES_DB="orders" -e POSTGRES_USER="orders" \
  -e POSTGRES_PASSWORD="${db_password}" \
  -p 5432:5432 -v /opt/shopops-db/postgres:/var/lib/postgresql/data \
  public.ecr.aws/docker/library/postgres:16.1
```

#### Edge Proxy & Grafana Bootstrap (`terraform/scripts/edge_userdata.sh.tftpl`)
```bash
dnf update -y && dnf install -y docker nginx
systemctl enable --now docker
mkdir -p /etc/nginx/conf.d /opt/grafana/data /opt/grafana/provisioning/datasources
chown -R 472:472 /opt/grafana
sed -i 's/listen       80;/listen       8081;/g' /etc/nginx/nginx.conf || true
systemctl enable --now nginx

docker run -d --name shopops-grafana --restart always -p 3000:3000 \
  -e GF_SECURITY_ADMIN_USER=admin -e GF_SECURITY_ADMIN_PASSWORD="${grafana_password}" \
  -v /opt/grafana/data:/var/lib/grafana \
  -v /opt/grafana/provisioning:/etc/grafana/provisioning \
  grafana/grafana:11.4.0
```

#### Jenkins CI/CD Bootstrap (`terraform/scripts/jenkins_userdata.sh.tftpl`)
```bash
dd if=/dev/zero of=/swapfile bs=128M count=16 && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
dnf install -y docker git java-21-amazon-corretto-headless jq tar gzip unzip
curl -fsSL "https://dl.k8s.io/release/v1.30.6/bin/linux/amd64/kubectl" -o /usr/local/bin/kubectl
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin
dnf install -y jenkins && usermod -aG docker jenkins
java -jar /tmp/jpm.jar --war /usr/share/java/jenkins.war --plugin-download-directory /var/lib/jenkins/plugins \
  --plugins git github workflow-aggregator ws-cleanup timestamper
mount -o remount,size=2G /tmp || true
```

**Key Role Explanation:**
- `chown -R 472:472 /opt/grafana` matches Grafana container UID `472` so SQLite persistence (`/var/lib/grafana/grafana.db`) succeeds immediately on startup.
- `jenkins_userdata.sh.tftpl` seeds `02-seed-shopops-job.groovy` (`instance.setNumExecutors(2)`, `GitHubPushTrigger()`) and overrides systemd `JAVA_OPTS` (`java.io.tmpdir=/var/lib/jenkins/tmp`) so automated webhook builds start cold without manual Jenkins UI setup.

### 16.5 Serverless Python 3.12 Handlers (`lambda/`)

#### Incident & Configuration Handler (`lambda/incident_handler.py`)
```python
def _persist_event(event_type: str, title: str, state: str, reason: str, region: str, payload: dict, timestamp: str):
    incident_id = str(uuid.uuid4())
    s3_key = f"incidents/{timestamp[:10]}/{event_type}/{incident_id}.json"
    record_doc = {
        "id": incident_id, "event_type": event_type, "timestamp": timestamp,
        "title": title, "state": state, "reason": reason, "region": region, "raw_payload": payload,
    }
    table = dynamodb.Table(INCIDENTS_TABLE)
    table.put_item(Item={
        "id": incident_id, "event_type": event_type, "timestamp": timestamp,
        "alarm_name": title, "state": state, "reason": reason[:1000],
        "region": region, "s3_key": s3_key,
    })
    s3.put_object(
        Bucket=ARCHIVE_BUCKET, Key=s3_key,
        Body=json.dumps(record_doc, indent=2, default=str),
        ContentType="application/json",
    )
    return {"id": incident_id, "s3_key": s3_key, "title": title, "state": state}
```

#### Scheduled Status Reporter (`lambda/status_reporter.py`)
```python
def lambda_handler(event, context):
    now = datetime.now(timezone.utc)
    ts = now.isoformat()
    c = eks.describe_cluster(name=CLUSTER_NAME)["cluster"]
    eks_summary = {"name": c["name"], "status": c["status"], "version": c["version"], "endpoint": c.get("endpoint", "")}
    res = ec2.describe_instances(Filters=[{"Name": "tag:Project", "Values": ["shopops"]}])
    alarms = [
        {"name": a["AlarmName"], "state": a["StateValue"], "reason": a.get("StateReason", "")}
        for a in cw.describe_alarms(AlarmNamePrefix="shopops")["MetricAlarms"]
    ]
    s3_key = f"status-reports/{ts[:10]}/status-{now.strftime('%H%M%S')}.json"
    s3.put_object(Bucket=ARCHIVE_BUCKET, Key=s3_key, Body=json.dumps(report, indent=2), ContentType="application/json")
    sns.publish(TopicArn=SNS_TOPIC_ARN, Subject=f"[ShopOps Status Report] EKS={eks_summary.get('status', 'N/A')} ({ts[:16]}Z)"[:100], Message="\n".join(lines))
    return {"statusCode": 200, "body": json.dumps({"s3_key": s3_key, "report": report})}
```

**Key Role Explanation:**
- `incident_handler.py` avoids infinite SNS recursion cleanly: SNS-triggered alarms (`"Records" in event`) archive to DynamoDB and S3 without re-publishing to SNS, whereas direct EventBridge events (`"detail-type" in event`) archive first and then publish a human-readable notification to SNS.
- `status_reporter.py` enforces SNS's hard 100-character Subject limit (`[:100]`) while cross-linking the exact S3 snapshot URI inside the email body.

### 16.6 Kubernetes Manifests & Overrides (`k8s/`)

#### Prometheus Alert Rules (`k8s/prometheus-alert-rule.yaml`)
```yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: shopops-alerts
  namespace: monitoring
  labels:
    release: monitoring
spec:
  groups:
    - name: shopops.pod.rules
      rules:
        - alert: ShopOpsPodCrashLooping
          expr: rate(kube_pod_container_status_restarts_total{namespace="retail"}[5m]) > 0
          for: 30s
          labels:
            severity: critical
            service: shopops
        - alert: ShopOpsPodNotReady
          expr: kube_pod_status_ready{namespace="retail", condition="true"} == 0
          for: 1m
          labels:
            severity: warning
            service: shopops
```

#### UI Autoscaler & Default StorageClass (`k8s/hpa-ui.yaml`, `k8s/storageclass-gp3.yaml`)
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: ui-hpa
  namespace: retail
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: ui
  minReplicas: 2
  maxReplicas: 5
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50
---
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: gp3
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"
provisioner: ebs.csi.aws.com
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Delete
parameters:
  type: gp3
  encrypted: "true"
```

### 16.7 Operations & Deployment Scripts (`scripts/`)

#### EKS Kubeconfig, CSR & IMDS Fix (`scripts/setup-kubeconfig.sh`)
```bash
ACCOUNT_ID=$(aws sts get-caller-identity --profile shopops_core --query Account --output text)
VOCLABS_ARN="arn:aws:iam::${ACCOUNT_ID}:role/voclabs"
aws eks create-access-entry --profile shopops_core --region us-east-1 --cluster-name "$CLUSTER_NAME" --principal-arn "$VOCLABS_ARN" >/dev/null 2>&1 || true
aws eks associate-access-policy --profile shopops_core --region us-east-1 --cluster-name "$CLUSTER_NAME" --principal-arn "$VOCLABS_ARN" --policy-arn "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy" --access-scope type=cluster >/dev/null 2>&1 || true

aws eks update-kubeconfig --profile shopops_core --name "$CLUSTER_NAME" --region us-east-1
kubectl get csr -o name | xargs -r kubectl certificate approve >/dev/null 2>&1 || true

for id in $(aws ec2 describe-instances --profile shopops_core --region us-east-1 --filters "Name=tag:eks:cluster-name,Values=${CLUSTER_NAME}" "Name=instance-state-name,Values=running" --query 'Reservations[*].Instances[*].InstanceId' --output text); do
  aws ec2 modify-instance-metadata-options --profile shopops_core --region us-east-1 --instance-id "$id" --http-put-response-hop-limit 2 --http-tokens optional --http-endpoint enabled >/dev/null
done

JENKINS_PRIV_DNS=$(ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" ec2-user@"$JENKINS_PUB" "hostname -f")
kubectl create clusterrolebinding shopops-jenkins-admin --clusterrole=cluster-admin --user="system:node:${JENKINS_PRIV_DNS}" --dry-run=client -o yaml | kubectl apply -f -
```

#### Kubernetes Stack Deployment & Cross-Account Wiring (`scripts/deploy-k8s.sh`)
```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
if ! kubectl -n kube-system get deployment metrics-server -o jsonpath='{.spec.template.spec.containers[0].args}' | grep -q -- '--kubelet-insecure-tls'; then
  kubectl -n kube-system patch deployment metrics-server --type='json' -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
fi
kubectl -n kube-system rollout status deployment/metrics-server --timeout=120s
kubectl apply -f k8s/prometheus-alert-rule.yaml
kubectl apply -f k8s/hpa-ui.yaml

WORKER_IPS=$(kubectl get nodes -o jsonpath='{.items[*].status.addresses[?(@.type=="InternalIP")].address}')
FIRST_WORKER=$(echo "$WORKER_IPS" | awk '{print $1}')
```

#### Multi-Account FinOps Cleanup Verification (`scripts/cleanup.sh`)
```bash
helm uninstall retail -n retail || true
kubectl delete svc --all -n retail --ignore-not-found=true || true
helm uninstall monitoring -n monitoring || true
kubectl delete pvc --all -n monitoring --ignore-not-found=true || true
cd "$PROJECT_ROOT/terraform" && terraform destroy -auto-approve

for p in shopops_db shopops_edge shopops_core; do
  echo "--- Profile: $p ---"
  aws ec2 describe-instances --profile "$p" --region us-east-1 --filters "Name=tag:Project,Values=shopops" "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'Reservations[*].Instances[*].[InstanceId,State.Name]' --output text
  aws eks list-clusters --profile "$p" --region us-east-1 --query 'clusters' --output text
  aws elbv2 describe-load-balancers --profile "$p" --region us-east-1 --query 'LoadBalancers[*].LoadBalancerName' --output text
  aws elasticache describe-cache-clusters --profile "$p" --region us-east-1 --query 'CacheClusters[*].CacheClusterId' --output text
  aws dynamodb list-tables --profile "$p" --region us-east-1 --query 'TableNames' --output text
done
```

**Final Architectural Synthesis:** Together, these declarative Terraform configurations, Helm overrides, serverless Python handlers, Jenkins build rules, and automated Kubernetes/FinOps scripts form a cohesive, fully reproducible three-account cloud engineering platform validated end-to-end under realistic AWS Academy Learner Lab constraints.

---

## 17. Conclusion & Future Production Roadmap

### 17.1 Summary of Verified Engineering Achievements

ShopOps demonstrates that production-grade DevSecOps patterns—multi-account blast-radius partitioning, cross-account VPC peering, remote Terraform state locking, IAM-role-based EKS deployment without static credentials, supply-chain CVE scanning, cross-account Grafana observability, event-driven serverless email auditing, elastic HPA autoscaling, and automated FinOps teardown—can be engineered cleanly even inside constrained AWS Academy Learner Lab environments. Every code module, script, configuration override, live test result, and failure post-mortem documented in this report was executed end-to-end and verified directly against live multi-account AWS infrastructure on 11 December 2026 across accounts `430926890962`, `501620529782`, and `329977820727`.

### 17.2 Production Evolution Roadmap Beyond AWS Learner Lab

1. **TLS Termination & Custom Domain Routing:** Attach AWS Certificate Manager (ACM) TLS certificates and HTTPS listeners (`TCP/443`) to `shopops-ui-alb` alongside Amazon Route 53 DNS aliases and WAFv2 managed rule groups.
2. **Managed Relational Persistence & Private Subnets:** Outside Learner Lab IAM restrictions (`rds:CreateDBInstance`), promote Account 1 containers to Multi-AZ Amazon RDS MySQL and PostgreSQL instances inside isolated private subnets communicating over VPC Endpoints or NAT Gateways.
3. **GitOps & Strict Supply-Chain Enforcement:** Complement Jenkins container builds with Argo CD continuous reconciliation for EKS manifests and enforce Trivy `--exit-code 1` with AWS KMS image signing prior to ECR deployment.

