terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

# Account 3 (Anis Guergouris) — Core EKS, ECR, Jenkins, Prometheus, SNS, Lambda, S3
provider "aws" {
  region  = var.aws_region
  profile = var.core_profile

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
      Tier      = "core"
    }
  }
}

provider "aws" {
  alias   = "core"
  region  = var.aws_region
  profile = var.core_profile

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
      Tier      = "core"
    }
  }
}

# Account 1 (Anes Abdelmalek) — Terraform State & Databases (DynamoDB, MySQL, PostgreSQL)
provider "aws" {
  alias   = "db"
  region  = var.aws_region
  profile = var.db_profile

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
      Tier      = "databases"
    }
  }
}

# Account 2 (Nazim Lebiad) — Edge (ElastiCache Redis, Grafana, Application Load Balancer)
provider "aws" {
  alias   = "edge"
  region  = var.aws_region
  profile = var.edge_profile

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
      Tier      = "edge"
    }
  }
}
