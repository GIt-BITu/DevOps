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
