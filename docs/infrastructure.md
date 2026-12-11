# ShopOps Infrastructure Guide (Terraform & AWS)

## 1. Multi-Provider State & Backend
- **State Backend:** Configured in `terraform/backend.tf` using S3 bucket `shopops-tfstate-430926890962` (versioning + encryption) and DynamoDB table `shopops-tfstate-lock` in Account 1 (`profile = "shopops_db"`).
- **Provider Aliases (`terraform/versions.tf`):**
  - `aws.db` → `shopops_db` (`430926890962`)
  - `aws.edge` → `shopops_edge` (`501620529782`)
  - `aws.core` (and default `aws`) → `shopops_core` (`329977820727`)

## 2. Cross-Account VPC Peering & Routing
| Peering Link | Requester | Accepter | Route Tables Updated |
| :--- | :--- | :--- | :--- |
| `core_to_db` | `10.3.0.0/16` (Acct 3) | `10.1.0.0/16` (Acct 1) | `core_public` ↔ `db_public` |
| `core_to_edge` | `10.3.0.0/16` (Acct 3) | `10.2.0.0/16` (Acct 2) | `core_public` ↔ `edge_public` |

## 3. Security & IAM Design
- **Zero Static Keys:** All EC2 instances (`db_host`, `edge_host`, `jenkins`, EKS worker nodes) use `LabInstanceProfile` (`LabRole`), and EKS cluster/nodegroup/Lambdas use `LabRole`.
- **Cross-Account Authorization:** Account 3 EKS pods and Lambdas authenticate to Account 1 DynamoDB (`shopops-carts`, `shopops-incidents`) via `aws_dynamodb_resource_policy` scoping access exclusively to `arn:aws:iam::329977820727:role/LabRole`.
- **EKS Access Entry:** `aws_eks_access_entry.lab_role` binds `AmazonEKSClusterAdminPolicy` to `LabRole`, allowing Jenkins EC2 to execute `aws eks update-kubeconfig && kubectl set image` without modifying `aws-auth` ConfigMaps manually.
- **Restricted Ports:** SSH (`22`), Jenkins (`8080`), Grafana (`3000`), and EKS NodePort debug range are restricted to `allowed_cidr` (`154.251.49.79/32`), GitHub Webhook IPv4 CIDRs, or internal peered VPC CIDRs.
