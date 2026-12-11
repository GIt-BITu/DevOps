# ShopOps CI/CD Pipeline Guide

## 1. Trigger & Security Model
- **Webhook Trigger:** GitHub repository `GIt-BITu/DevOps` sends HTTP `POST` push payloads to `http://<jenkins-public-ip>:8080/github-webhook/`.
- **Restricted Ingress:** `aws_security_group.jenkins` restricts port `8080` strictly to `var.allowed_cidr` and official GitHub Webhook IPv4 CIDRs.
- **Zero Static Keys:** The Jenkins EC2 (`t3.small`, Amazon Linux 2023) assumes `LabInstanceProfile` (`LabRole`), authenticating to ECR (`aws ecr get-login-password`) and EKS (`aws eks update-kubeconfig` via `aws_eks_access_entry.lab_role`) without stored AWS keys.

## 2. Declarative Pipeline Stages (`Jenkinsfile`)
1. **Resolve AWS Account & ECR:** Fetches Account 3 ID dynamically via `aws sts get-caller-identity` and constructs `${AWS_ACCOUNT}.dkr.ecr.us-east-1.amazonaws.com/retail-ui:${BUILD_NUMBER}`.
2. **Build Docker Image:** Executes multi-stage Maven + Amazon Corretto 21 build (`docker build -t ${IMAGE_TAG} src/ui`).
3. **Trivy Security Scan:** Runs `TMPDIR=/var/lib/jenkins/tmp trivy image --cache-dir /var/lib/jenkins/.cache/trivy --severity HIGH,CRITICAL --exit-code 0 ${IMAGE_TAG}` using the 30 GB EBS disk instead of RAM-backed `/tmp`.
4. **Push to Amazon ECR:** Logs into ECR and pushes the tagged image.
5. **Deploy to Amazon EKS:** Updates kubeconfig, runs `kubectl set image deployment/ui ui=${IMAGE_TAG} -n retail`, and verifies zero-downtime rollout via `kubectl rollout status deployment/ui -n retail --timeout=180s`.
6. **Post-Build Email & Cleanup:** Publishes a build status & configuration change summary to SNS (`shopops-alerts` → `anes.abdelmalek@univ-constantine2.dz`) and cleans the workspace (`cleanWs()`).
