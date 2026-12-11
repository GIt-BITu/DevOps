# terraform/main.tf — Shared Data Sources & SSH Key Pairs across all 3 AWS Learner Lab Accounts

data "aws_caller_identity" "db" {
  provider = aws.db
}

data "aws_caller_identity" "edge" {
  provider = aws.edge
}

data "aws_caller_identity" "core" {
  provider = aws.core
}

data "aws_iam_role" "core_lab_role" {
  provider = aws.core
  name     = "LabRole"
}

data "aws_ssm_parameter" "al2023_ami_db" {
  provider = aws.db
  name     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_ssm_parameter" "al2023_ami_edge" {
  provider = aws.edge
  name     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_ssm_parameter" "al2023_ami_core" {
  provider = aws.core
  name     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_key_pair" "db" {
  provider   = aws.db
  key_name   = "${var.project_name}-key"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

resource "aws_key_pair" "edge" {
  provider   = aws.edge
  key_name   = "${var.project_name}-key"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

resource "aws_key_pair" "core" {
  provider   = aws.core
  key_name   = "${var.project_name}-key"
  public_key = file(pathexpand(var.ssh_public_key_path))
}
