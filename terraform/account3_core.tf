# terraform/account3_core.tf — Account 3 (329977820727, Anis Guergouris)
# Hosts VPC Peering, Amazon EKS Cluster (v1.30 + 2x t3.medium + EBS CSI), and Amazon ECR

# 1. VPC 10.3.0.0/16 (2 Public Subnets + IGW, Zero NAT Gateway)
resource "aws_vpc" "core" {
  provider             = aws.core
  cidr_block           = "10.3.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-core-vpc"
  }
}

resource "aws_internet_gateway" "core" {
  provider = aws.core
  vpc_id   = aws_vpc.core.id

  tags = {
    Name = "${var.project_name}-core-igw"
  }
}

resource "aws_subnet" "core_public" {
  provider                = aws.core
  count                   = 2
  vpc_id                  = aws_vpc.core.id
  cidr_block              = cidrsubnet(aws_vpc.core.cidr_block, 8, count.index + 1)
  availability_zone       = "${var.aws_region}${count.index == 0 ? "a" : "b"}"
  map_public_ip_on_launch = true

  tags = {
    Name                                        = "${var.project_name}-core-public-${count.index + 1}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/elb"                    = "1"
  }
}

resource "aws_route_table" "core_public" {
  provider = aws.core
  vpc_id   = aws_vpc.core.id

  tags = {
    Name = "${var.project_name}-core-rt"
  }
}

resource "aws_route" "core_igw" {
  provider               = aws.core
  route_table_id         = aws_route_table.core_public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.core.id
}

resource "aws_route_table_association" "core_public" {
  provider       = aws.core
  count          = 2
  subnet_id      = aws_subnet.core_public[count.index].id
  route_table_id = aws_route_table.core_public.id
}

# 2. Cross-Account VPC Peering (Core <-> Databases & Core <-> Edge)
resource "aws_vpc_peering_connection" "core_to_db" {
  provider      = aws.core
  vpc_id        = aws_vpc.core.id
  peer_vpc_id   = aws_vpc.db.id
  peer_owner_id = data.aws_caller_identity.db.account_id
  peer_region   = var.aws_region
  auto_accept   = false

  tags = {
    Name = "${var.project_name}-peer-core-db"
  }
}

resource "aws_vpc_peering_connection_accepter" "db_accept" {
  provider                  = aws.db
  vpc_peering_connection_id = aws_vpc_peering_connection.core_to_db.id
  auto_accept               = true
}

resource "aws_route" "core_to_db" {
  provider                  = aws.core
  route_table_id            = aws_route_table.core_public.id
  destination_cidr_block    = aws_vpc.db.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.core_to_db.id
  depends_on                = [aws_vpc_peering_connection_accepter.db_accept]
}

resource "aws_route" "db_to_core" {
  provider                  = aws.db
  route_table_id            = aws_route_table.db_public.id
  destination_cidr_block    = aws_vpc.core.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.core_to_db.id
  depends_on                = [aws_vpc_peering_connection_accepter.db_accept]
}

resource "aws_vpc_peering_connection" "core_to_edge" {
  provider      = aws.core
  vpc_id        = aws_vpc.core.id
  peer_vpc_id   = aws_vpc.edge.id
  peer_owner_id = data.aws_caller_identity.edge.account_id
  peer_region   = var.aws_region
  auto_accept   = false

  tags = {
    Name = "${var.project_name}-peer-core-edge"
  }
}

resource "aws_vpc_peering_connection_accepter" "edge_accept" {
  provider                  = aws.edge
  vpc_peering_connection_id = aws_vpc_peering_connection.core_to_edge.id
  auto_accept               = true
}

resource "aws_route" "core_to_edge" {
  provider                  = aws.core
  route_table_id            = aws_route_table.core_public.id
  destination_cidr_block    = aws_vpc.edge.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.core_to_edge.id
  depends_on                = [aws_vpc_peering_connection_accepter.edge_accept]
}

resource "aws_route" "edge_to_core" {
  provider                  = aws.edge
  route_table_id            = aws_route_table.edge_public.id
  destination_cidr_block    = aws_vpc.core.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.core_to_edge.id
  depends_on                = [aws_vpc_peering_connection_accepter.edge_accept]
}

# 3. Amazon ECR Repository
resource "aws_ecr_repository" "ui" {
  provider     = aws.core
  name         = "retail-ui"
  force_delete = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

# 4. Amazon EKS Cluster + Managed Node Group + LabRole Access Entry + EBS CSI Add-on
resource "aws_eks_cluster" "shopops" {
  provider = aws.core
  name     = var.cluster_name
  role_arn = data.aws_iam_role.core_lab_role.arn
  version  = var.eks_version

  vpc_config {
    subnet_ids             = aws_subnet.core_public[*].id
    endpoint_public_access = true
    public_access_cidrs    = ["0.0.0.0/0"]
  }

  access_config {
    authentication_mode = "API_AND_CONFIG_MAP"
  }
}

# Note: Do NOT add a STANDARD aws_eks_access_entry for LabRole because EKS worker nodes also assume LabRole;
# overriding aws-auth with a STANDARD access entry strips the system:node:{{EC2PrivateDNSName}} identity
# and blocks kubelet-serving CSRs. Instead, scripts/setup-kubeconfig.sh binds Jenkins EC2's
# system:node:<private-dns> identity to cluster-admin via Kubernetes RBAC.

resource "aws_eks_node_group" "workers" {
  provider        = aws.core
  cluster_name    = aws_eks_cluster.shopops.name
  node_group_name = "${var.project_name}-workers"
  node_role_arn   = data.aws_iam_role.core_lab_role.arn
  subnet_ids      = aws_subnet.core_public[*].id
  instance_types  = ["t3.medium"]

  scaling_config {
    desired_size = 2
    max_size     = 3
    min_size     = 1
  }

  depends_on = [aws_eks_cluster.shopops]
}

# Allow Account 2 Edge Proxy / Grafana (10.2.0.0/16) to reach EKS NodePorts (UI :30080, Prometheus :30900)
resource "aws_security_group_rule" "eks_allow_edge_vpc" {
  provider          = aws.core
  type              = "ingress"
  from_port         = 30000
  to_port           = 32767
  protocol          = "tcp"
  cidr_blocks       = ["10.2.0.0/16", var.allowed_cidr]
  security_group_id = aws_eks_cluster.shopops.vpc_config[0].cluster_security_group_id
  description       = "Allow Account 2 ALB Proxy & Grafana and Operator CIDR to EKS NodePorts"
}

resource "aws_eks_addon" "ebs_csi" {
  provider     = aws.core
  cluster_name = aws_eks_cluster.shopops.name
  addon_name   = "aws-ebs-csi-driver"

  depends_on = [aws_eks_node_group.workers]
}
