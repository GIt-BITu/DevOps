terraform {
  backend "s3" {
    bucket  = "shopops-tfstate-092942940327"
    key     = "shopops/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
    # In AWS Academy Learner Lab (where user role has dynamodb:PutItem), uncomment:
    # dynamodb_table = "shopops-tfstate-lock"
  }
}
