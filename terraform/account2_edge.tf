# terraform/account2_edge.tf — Account 2 (501620529782, Nazim Lebiad)
# Hosts ElastiCache Redis, Grafana Server, and Public Application Load Balancer (ALB)

resource "random_password" "grafana_password" {
  length  = 16
  special = false
}

# 1. VPC 10.2.0.0/16 (2 Public Subnets + IGW, Zero NAT Gateway)
resource "aws_vpc" "edge" {
  provider             = aws.edge
  cidr_block           = "10.2.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-edge-vpc"
  }
}

resource "aws_internet_gateway" "edge" {
  provider = aws.edge
  vpc_id   = aws_vpc.edge.id

  tags = {
    Name = "${var.project_name}-edge-igw"
  }
}

resource "aws_subnet" "edge_public" {
  provider                = aws.edge
  count                   = 2
  vpc_id                  = aws_vpc.edge.id
  cidr_block              = cidrsubnet(aws_vpc.edge.cidr_block, 8, count.index + 1)
  availability_zone       = "${var.aws_region}${count.index == 0 ? "a" : "b"}"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-edge-public-${count.index + 1}"
  }
}

resource "aws_route_table" "edge_public" {
  provider = aws.edge
  vpc_id   = aws_vpc.edge.id

  tags = {
    Name = "${var.project_name}-edge-rt"
  }
}

resource "aws_route" "edge_igw" {
  provider               = aws.edge
  route_table_id         = aws_route_table.edge_public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.edge.id
}

resource "aws_route_table_association" "edge_public" {
  provider       = aws.edge
  count          = 2
  subnet_id      = aws_subnet.edge_public[count.index].id
  route_table_id = aws_route_table.edge_public.id
}

# 2. Managed Amazon ElastiCache Redis (for checkout microservice in Account 3)
resource "aws_elasticache_subnet_group" "redis" {
  provider   = aws.edge
  name       = "${var.project_name}-redis-subnets"
  subnet_ids = aws_subnet.edge_public[*].id
}

resource "aws_security_group" "redis" {
  provider    = aws.edge
  name        = "${var.project_name}-redis-sg"
  description = "Allow Redis 6379 from peered Account 3 EKS VPC (10.3.0.0/16)"
  vpc_id      = aws_vpc.edge.id

  ingress {
    description = "Redis from Account 3 EKS VPC"
    from_port   = 6379
    to_port     = 6379
    protocol    = "tcp"
    cidr_blocks = ["10.3.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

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

# 3. Grafana + Nginx Edge Reverse Proxy EC2 (routes ALB traffic across VPC peering to Account 3 EKS)
resource "aws_security_group" "alb" {
  provider    = aws.edge
  name        = "${var.project_name}-alb-sg"
  description = "Allow public HTTP :80 to Retail Store ALB"
  vpc_id      = aws_vpc.edge.id

  ingress {
    description = "HTTP access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "edge_host" {
  provider    = aws.edge
  name        = "${var.project_name}-edge-host-sg"
  description = "Allow ALB :8080, Grafana :3000 (operator), and SSH :22 (operator)"
  vpc_id      = aws_vpc.edge.id

  ingress {
    description     = "HTTP proxy from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    description = "Grafana UI from operator CIDR"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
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

resource "aws_instance" "edge_host" {
  provider                    = aws.edge
  ami                         = data.aws_ssm_parameter.al2023_ami_edge.value
  instance_type               = "t3.small"
  subnet_id                   = aws_subnet.edge_public[0].id
  vpc_security_group_ids      = [aws_security_group.edge_host.id]
  key_name                    = aws_key_pair.edge.key_name
  iam_instance_profile        = "LabInstanceProfile"
  associate_public_ip_address = true

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
  }

  user_data = templatefile("${path.module}/scripts/edge_userdata.sh.tftpl", {
    grafana_password = random_password.grafana_password.result
  })

  tags = {
    Name = "${var.project_name}-edge-grafana-proxy"
  }
}

# 4. AWS Application Load Balancer (Account 2)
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

resource "aws_lb_target_group_attachment" "edge_proxy" {
  provider         = aws.edge
  target_group_arn = aws_lb_target_group.ui.arn
  target_id        = aws_instance.edge_host.id
  port             = 8080
}

resource "aws_lb_listener" "http" {
  provider          = aws.edge
  load_balancer_arn = aws_lb.retail_ui.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.ui.arn
  }
}
