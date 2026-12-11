# terraform/account1_db.tf — Account 1 (430926890962, Anes Abdelmalek)
# Hosts Terraform Remote State (S3 + DynamoDB Lock), DynamoDB (carts & incidents), and MySQL/PostgreSQL DB Host

resource "random_password" "db_password" {
  length  = 20
  special = false
}

# 1. VPC 10.1.0.0/16 (2 Public Subnets + IGW, Zero NAT Gateway)
resource "aws_vpc" "db" {
  provider             = aws.db
  cidr_block           = "10.1.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-db-vpc"
  }
}

resource "aws_internet_gateway" "db" {
  provider = aws.db
  vpc_id   = aws_vpc.db.id

  tags = {
    Name = "${var.project_name}-db-igw"
  }
}

resource "aws_subnet" "db_public" {
  provider                = aws.db
  count                   = 2
  vpc_id                  = aws_vpc.db.id
  cidr_block              = cidrsubnet(aws_vpc.db.cidr_block, 8, count.index + 1)
  availability_zone       = "${var.aws_region}${count.index == 0 ? "a" : "b"}"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-db-public-${count.index + 1}"
  }
}

resource "aws_route_table" "db_public" {
  provider = aws.db
  vpc_id   = aws_vpc.db.id

  tags = {
    Name = "${var.project_name}-db-rt"
  }
}

resource "aws_route" "db_igw" {
  provider               = aws.db
  route_table_id         = aws_route_table.db_public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.db.id
}

resource "aws_route_table_association" "db_public" {
  provider       = aws.db
  count          = 2
  subnet_id      = aws_subnet.db_public[count.index].id
  route_table_id = aws_route_table.db_public.id
}

# 2. Relational Databases Host (MySQL 8.0 for catalog + PostgreSQL 16.1 for orders)
resource "aws_security_group" "db_host" {
  provider    = aws.db
  name        = "${var.project_name}-db-sg"
  description = "Allow MySQL/PostgreSQL from peered Account 3 Core VPC (10.3.0.0/16) and SSH from operator"
  vpc_id      = aws_vpc.db.id

  ingress {
    description = "MySQL 8.0 from Account 3 EKS VPC"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["10.3.0.0/16"]
  }

  ingress {
    description = "PostgreSQL 16 from Account 3 EKS VPC"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["10.3.0.0/16"]
  }

  ingress {
    description = "SSH from operator CIDR"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "db_host" {
  provider                    = aws.db
  ami                         = data.aws_ssm_parameter.al2023_ami_db.value
  instance_type               = "t3.small"
  subnet_id                   = aws_subnet.db_public[0].id
  vpc_security_group_ids      = [aws_security_group.db_host.id]
  key_name                    = aws_key_pair.db.key_name
  iam_instance_profile        = "LabInstanceProfile"
  associate_public_ip_address = true

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
  }

  user_data = templatefile("${path.module}/scripts/db_userdata.sh.tftpl", {
    db_password = random_password.db_password.result
  })

  tags = {
    Name = "${var.project_name}-db-mysql-postgres"
  }
}

# 3. Managed Amazon DynamoDB Tables + Cross-Account Resource Policies for Account 3 LabRole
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
    Statement = [
      {
        Sid    = "AllowAccount3CoreLabRole"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.core.account_id}:role/LabRole"
        }
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
          "dynamodb:Scan",
          "dynamodb:BatchGetItem",
          "dynamodb:BatchWriteItem",
          "dynamodb:DescribeTable"
        ]
        Resource = [
          aws_dynamodb_table.carts.arn,
          "${aws_dynamodb_table.carts.arn}/index/*"
        ]
      }
    ]
  })
}

resource "aws_dynamodb_table" "incidents" {
  provider     = aws.db
  name         = "shopops-incidents"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

resource "aws_dynamodb_resource_policy" "incidents_cross_account" {
  provider     = aws.db
  resource_arn = aws_dynamodb_table.incidents.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowAccount3LambdaLabRole"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.core.account_id}:role/LabRole"
        }
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Scan",
          "dynamodb:UpdateItem",
          "dynamodb:DescribeTable"
        ]
        Resource = [
          aws_dynamodb_table.incidents.arn
        ]
      }
    ]
  })
}
