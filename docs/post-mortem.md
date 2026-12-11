# ShopOps — Blameless Post-Mortem Reports

**Authors:** Anes Abdelmalek, Nazim Lebiad, Anis Guergouris  
**Repository:** [GIt-BITu/DevOps](https://github.com/GIt-BITu/DevOps)

---

## Incident Report #2 — Multi-Account EKS `v1.33` Migration & Validation (December 11, 2026)

**Environment:** 3 AWS Academy Learner Lab Accounts (`us-east-1`): `430926890962` (`shopops_db`), `501620529782` (`shopops_edge`), `329977820727` (`shopops_core`)  
**Severity:** SEV-2 (EKS Pod IMDSv2 Credential Blocks, `kubelet-serving` CSR Issuance Failure & Edge Nginx Quoting Defect)

### 1. Executive Summary
During migration from the single-account k3s proof-of-concept to the production **3-Account Amazon EKS `v1.33` architecture**, four platform integration issues surfaced and were permanently automated in Terraform and deployment scripts:
1. **EKS Pod IMDS Hop Limit (`HttpPutResponseHopLimit = 1`):** Managed Node Group EC2 instances defaulted to hop limit `1`, preventing `ebs-csi-controller` and `carts` pods from retrieving `LabRole` credentials (`169.254.169.254`).
2. **Shared `LabRole` EKS Access Entry Conflict (`tls: internal error`):** Creating an `aws_eks_access_entry` (`type = "STANDARD"`) for `LabRole` overrode `aws-auth` (`system:node:{{EC2PrivateDNSName}}`), causing `kubernetes.io/kubelet-serving` CSRs to remain `Approved` without `Issued`, breaking `kubectl logs` and `metrics-server` `/readyz`.
3. **AWS Academy SCP Deny on S3 ObjectLock:** Terraform's native `aws_s3_bucket` resource failed refresh due to an explicit SCP deny on `s3:GetBucketObjectLockConfiguration`.
4. **Edge Proxy Quoting & Groovy Env Interpolation:** Nested shell quotes in `scripts/deploy-k8s.sh` stripped `$host` in `/etc/nginx/conf.d/shopops-upstream.conf`, and `metrics-server` required `--kubelet-insecure-tls` + valid kubelet CSRs for HPA metrics.

### 2. Timeline (UTC — December 11, 2026)
| Time (UTC) | Event |
| :--- | :--- |
| **14:05** | `terraform apply` hit AWS SCP `AccessDenied` on `s3:GetBucketObjectLockConfiguration` and EKS `1.30` unsupported version error; updated to EKS `v1.33` and CLI-managed `null_resource.incidents_bucket`. |
| **14:35** | `ebs-csi-controller` pods stalled `CrashLoopBackOff` / pending PVC binding due to IMDSv2 hop limit `1` on worker EC2s (`i-0aa1e7aab22af4d7b`, `i-0bb97d37b349b007a`); updated instances to `--http-put-response-hop-limit 2` -> CSI pods reached `6/6 Running`. |
| **15:06** | `kubectl logs` and `metrics-server` failed (`remote error: tls: internal error` on `:10250`); root-caused to `STANDARD` `LabRole` EKS access entry overriding `aws-auth` `system:node:{{EC2PrivateDNSName}}`. |
| **15:19** | Removed `STANDARD` `LabRole` access entry, bound Jenkins EC2 (`system:node:ip-10-3-1-37.ec2.internal`) to `cluster-admin` via RBAC `ClusterRoleBinding shopops-jenkins-admin`, and rebooted workers -> CSRs transitioned to **`Approved,Issued`** and `metrics-server` + HPA (`cpu: 2%/50%`) stabilized. |
| **15:28** | Fixed Nginx heredoc streaming in `scripts/deploy-k8s.sh`, pushed commit `d16d1e7` triggering GitHub Webhook (`200 OK`) -> Jenkins Build `#1` (`323s`, `Finished: SUCCESS`, ECR push + EKS rollout + SNS `MessageId: 96ab0d21-bc65-5296-96bc-6eb7a65d4080`). |
| **15:30–15:43** | Verified `shopops-carts` DynamoDB persistence (`Aqua Ace GT`), Prometheus `ShopOpsPodCrashLooping` `FIRING`, CloudWatch + `shopops-status-reporter` Lambda across Account 1 DynamoDB & Account 3 S3, HPA scaling `2 -> 5` replicas (`496%/50%` CPU), and `kubectl rollout undo`. |

### 3. Action Items & Preventive Controls (Completed)
| Action Item | Owner | Implementation |
| :--- | :--- | :--- |
| Enforce `http_put_response_hop_limit = 2` on all EKS worker EC2s | Anes Abdelmalek | `scripts/setup-kubeconfig.sh` |
| Preserve `aws-auth` for `LabRole` workers, auto-approve CSRs & bind Jenkins node RBAC | Anis Guergouris | `terraform/account3_core.tf`, `scripts/setup-kubeconfig.sh` |
| Stream Account 2 Nginx upstream & Grafana datasource cleanly via `ssh ... sudo tee` | Nazim Lebiad | `scripts/deploy-k8s.sh` |
| Automate `metrics-server` installation for EKS HPA | ShopOps Team | `scripts/deploy-k8s.sh` |
| Safe `env.*` Groovy lookups in Jenkins `post {}` SNS alerts | ShopOps Team | `Jenkinsfile` |

---

## Incident Report #1 — Initial Single-Account Validation (December 6, 2026)

**Environment:** Single-Account AWS Sandbox (`us-east-1`, Account `092942940327`)  
**Severity:** SEV-2 (CI/CD Pipeline Stall & Observability Startup Degradation during Deployment Validation)

### 1. Executive Summary
During initial deployment and end-to-end validation of the **ShopOps** prototype, three infrastructure bottlenecks were encountered and resolved: (1) Jenkins builds stalled and failed Trivy Java vulnerability scanning due to `/tmp` being backed by a 955 MiB `tmpfs` RAM disk on `t3.small`, (2) Grafana experienced `SQLITE_BUSY` startup timeouts under an overly restrictive `256Mi` memory limit, and (3) a simulated `CrashLoopBackOff` pod (`crashloop-test`) plus high worker CPU event validated automated alerting across Prometheus, CloudWatch, SNS, Lambda, DynamoDB, and S3. **Zero customer-facing downtime** occurred on the storefront.

### 2. Root Cause Analysis
1. **Ephemeral `tmpfs` Sizing on Amazon Linux 2023 (`t3.small`):** AL2023 mounts `/tmp` as `tmpfs` at 50% of RAM (~955 MiB on 2 GB `t3.small`). Both Jenkins' 1 GB disk threshold and Trivy's 965 MiB Java vulnerability DB exceeded that `tmpfs` budget. Resolved by mounting 2 GB swap, 2 GB `/tmp`, `JAVA_OPTS="-Djava.io.tmpdir=/var/lib/jenkins/tmp"`, and `--cache-dir /var/lib/jenkins/.cache/trivy`.
2. **Grafana Container Memory Headroom:** Raised Grafana container allocation (`256Mi` request / `512Mi` limit, later promoted to dedicated Account 2 EC2 Docker container for multi-account isolation).
3. **Mandatory FinOps Teardown:** Enforced `scripts/cleanup.sh` across all active accounts at the end of every lab validation session.
