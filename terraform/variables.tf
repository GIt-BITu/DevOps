variable "aws_region" {
  description = "AWS region for all 3 Learner Lab accounts"
  type        = string
  default     = "us-east-1"
}

variable "db_profile" {
  description = "AWS CLI profile for Account 1 (Terraform state & Databases)"
  type        = string
  default     = "shopops_db"
}

variable "edge_profile" {
  description = "AWS CLI profile for Account 2 (Redis, Grafana & Load Balancer)"
  type        = string
  default     = "shopops_edge"
}

variable "core_profile" {
  description = "AWS CLI profile for Account 3 (EKS, ECR, Jenkins, Prometheus, Monitoring & Serverless)"
  type        = string
  default     = "shopops_core"
}

variable "project_name" {
  description = "Project prefix for tags and resource names"
  type        = string
  default     = "shopops"
}

variable "cluster_name" {
  description = "Amazon EKS cluster name"
  type        = string
  default     = "eks-shopops"
}

variable "eks_version" {
  description = "Amazon EKS Kubernetes version"
  type        = string
  default     = "1.33"
}

variable "allowed_cidr" {
  description = "Operator public IP CIDR allowed for SSH, Jenkins, Grafana, and EKS access"
  type        = string
  default     = "154.251.49.79/32"
}

variable "alert_email" {
  description = "Email address for CloudWatch alarms, status reports, and configuration change notifications"
  type        = string
  default     = "anes.abdelmalek@univ-constantine2.dz"
}

variable "github_webhook_cidrs" {
  description = "Official GitHub Webhook IPv4 CIDRs allowed to reach Jenkins port 8080"
  type        = list(string)
  default = [
    "192.30.252.0/22",
    "185.199.108.0/22",
    "140.82.112.0/20",
    "143.55.64.0/20",
    "9.234.106.48/28",
    "9.234.98.160/28",
    "9.234.98.176/28"
  ]
}

variable "ssh_public_key_path" {
  description = "Path to local SSH public key registered in AWS EC2"
  type        = string
  default     = "~/.ssh/shopops-key.pub"
}

variable "github_repo_url" {
  description = "GitHub repository URL for Jenkins Pipeline checkout"
  type        = string
  default     = "https://github.com/GIt-BITu/DevOps.git"
}
