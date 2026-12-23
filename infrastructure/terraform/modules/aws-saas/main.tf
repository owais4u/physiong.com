data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

locals {
  prefix = "${var.name}-${var.environment}"
  azs    = slice(data.aws_availability_zones.available.names, 0, 2)
  common_tags = merge(var.tags, {
    Product     = "PhysioNG"
    Environment = var.environment
    ManagedBy   = "Terraform"
  })
}

resource "aws_kms_key" "data" {
  description             = "PhysioNG ${var.environment} data encryption"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  tags                    = local.common_tags
}

resource "aws_kms_alias" "data" {
  name          = "alias/${local.prefix}-data"
  target_key_id = aws_kms_key.data.key_id
}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "${local.prefix}-vpc" })
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = merge(local.common_tags, { Name = "${local.prefix}-igw" })
}

resource "aws_subnet" "public" {
  for_each                = { for index, az in local.azs : index => az }
  vpc_id                  = aws_vpc.main.id
  availability_zone       = each.value
  cidr_block              = cidrsubnet(var.vpc_cidr, 4, tonumber(each.key))
  map_public_ip_on_launch = false
  tags = merge(local.common_tags, {
    Name                                    = "${local.prefix}-public-${each.value}"
    "kubernetes.io/role/elb"                = "1"
    "kubernetes.io/cluster/${local.prefix}" = "shared"
  })
}

resource "aws_subnet" "application" {
  for_each          = { for index, az in local.azs : index => az }
  vpc_id            = aws_vpc.main.id
  availability_zone = each.value
  cidr_block        = cidrsubnet(var.vpc_cidr, 4, 2 + tonumber(each.key))
  tags = merge(local.common_tags, {
    Name                                    = "${local.prefix}-app-${each.value}"
    "kubernetes.io/role/internal-elb"       = "1"
    "kubernetes.io/cluster/${local.prefix}" = "shared"
  })
}

resource "aws_subnet" "data" {
  for_each          = { for index, az in local.azs : index => az }
  vpc_id            = aws_vpc.main.id
  availability_zone = each.value
  cidr_block        = cidrsubnet(var.vpc_cidr, 4, 4 + tonumber(each.key))
  tags              = merge(local.common_tags, { Name = "${local.prefix}-data-${each.value}" })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  tags   = merge(local.common_tags, { Name = "${local.prefix}-public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  count  = var.environment == "prod" ? length(local.azs) : 1
  domain = "vpc"
  tags   = merge(local.common_tags, { Name = "${local.prefix}-nat-${count.index}" })
}

resource "aws_nat_gateway" "main" {
  count         = var.environment == "prod" ? length(local.azs) : 1
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[tostring(count.index)].id
  depends_on    = [aws_internet_gateway.main]
  tags          = merge(local.common_tags, { Name = "${local.prefix}-nat-${count.index}" })
}

resource "aws_route_table" "application" {
  for_each = aws_subnet.application
  vpc_id   = aws_vpc.main.id
  tags     = merge(local.common_tags, { Name = "${local.prefix}-app-${each.key}" })
}

resource "aws_route" "application_egress" {
  for_each               = aws_route_table.application
  route_table_id         = each.value.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[var.environment == "prod" ? tonumber(each.key) : 0].id
}

resource "aws_route_table_association" "application" {
  for_each       = aws_subnet.application
  subnet_id      = each.value.id
  route_table_id = aws_route_table.application[each.key].id
}

resource "aws_route_table" "data" {
  for_each = aws_subnet.data
  vpc_id   = aws_vpc.main.id
  tags     = merge(local.common_tags, { Name = "${local.prefix}-data-${each.key}" })
}

resource "aws_route_table_association" "data" {
  for_each       = aws_subnet.data
  subnet_id      = each.value.id
  route_table_id = aws_route_table.data[each.key].id
}

resource "aws_security_group" "eks_cluster" {
  name        = "${local.prefix}-eks-cluster"
  description = "EKS control plane traffic from managed worker nodes"
  vpc_id      = aws_vpc.main.id
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = local.common_tags
}

resource "aws_security_group" "eks_nodes" {
  name        = "${local.prefix}-eks-nodes"
  description = "Private EKS worker nodes; no public ingress"
  vpc_id      = aws_vpc.main.id
  ingress {
    description = "Node-to-node and pod traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }
  ingress {
    description     = "Kubernetes API from worker nodes"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_cluster.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = local.common_tags
}

resource "aws_launch_template" "eks_nodes" {
  name_prefix            = "${local.prefix}-nodes-"
  update_default_version = true
  vpc_security_group_ids = [aws_security_group.eks_nodes.id, aws_security_group.eks_cluster.id]
  tag_specifications {
    resource_type = "instance"
    tags          = merge(local.common_tags, { Name = "${local.prefix}-worker" })
  }
  tags = local.common_tags
}

resource "aws_security_group_rule" "cluster_to_nodes" {
  type                     = "ingress"
  description              = "EKS control plane to worker kubelet"
  from_port                = 1025
  to_port                  = 65535
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_nodes.id
  source_security_group_id = aws_security_group.eks_cluster.id
}

resource "aws_iam_role" "eks_cluster" {
  name = "${local.prefix}-eks-cluster"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "eks.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "eks_cluster" {
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy" "eks_cluster_kms" {
  name = "${local.prefix}-eks-kms"
  role = aws_iam_role.eks_cluster.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["kms:CreateGrant", "kms:DescribeKey", "kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey*"]
      Resource = aws_kms_key.data.arn
    }]
  })
}

resource "aws_iam_role" "eks_nodes" {
  name = "${local.prefix}-eks-nodes"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "eks_nodes" {
  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
  ])
  role       = aws_iam_role.eks_nodes.name
  policy_arn = each.value
}

resource "aws_cloudwatch_log_group" "eks" {
  name              = "/aws/eks/${local.prefix}/cluster"
  retention_in_days = var.environment == "prod" ? 365 : 30
  kms_key_id        = aws_kms_key.data.arn
  tags              = local.common_tags
}

resource "aws_eks_cluster" "main" {
  name                          = local.prefix
  role_arn                      = aws_iam_role.eks_cluster.arn
  version                       = var.kubernetes_version
  enabled_cluster_log_types     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  bootstrap_self_managed_addons = true
  access_config { authentication_mode = "API" }
  vpc_config {
    subnet_ids              = values(aws_subnet.application)[*].id
    security_group_ids      = [aws_security_group.eks_cluster.id]
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = var.cluster_public_access_cidrs
  }
  encryption_config {
    provider { key_arn = aws_kms_key.data.arn }
    resources = ["secrets"]
  }
  depends_on = [aws_iam_role_policy_attachment.eks_cluster, aws_iam_role_policy.eks_cluster_kms, aws_cloudwatch_log_group.eks]
  tags       = local.common_tags
}

resource "aws_eks_access_entry" "admin" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = var.cluster_admin_role_arn
  type          = "STANDARD"
  tags          = local.common_tags
}

resource "aws_eks_access_policy_association" "admin" {
  cluster_name  = aws_eks_cluster.main.name
  principal_arn = var.cluster_admin_role_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  access_scope { type = "cluster" }
  depends_on = [aws_eks_access_entry.admin]
}

resource "aws_eks_node_group" "main" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${local.prefix}-application"
  node_role_arn   = aws_iam_role.eks_nodes.arn
  subnet_ids      = values(aws_subnet.application)[*].id
  instance_types  = var.node_instance_types
  capacity_type   = "ON_DEMAND"
  launch_template {
    id      = aws_launch_template.eks_nodes.id
    version = aws_launch_template.eks_nodes.latest_version
  }
  scaling_config {
    min_size     = var.node_min_size
    desired_size = var.node_desired_size
    max_size     = var.node_max_size
  }
  update_config { max_unavailable = 1 }
  labels     = { workload = "application", environment = var.environment }
  depends_on = [aws_iam_role_policy_attachment.eks_nodes, aws_eks_access_policy_association.admin]
  tags       = local.common_tags
}

resource "aws_security_group" "postgres" {
  name        = "${local.prefix}-postgres"
  description = "PostgreSQL accepts connections only from EKS worker nodes"
  vpc_id      = aws_vpc.main.id
  ingress {
    description     = "PostgreSQL from EKS nodes"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_nodes.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = local.common_tags
}

resource "aws_db_subnet_group" "main" {
  name       = "${local.prefix}-postgres"
  subnet_ids = values(aws_subnet.data)[*].id
  tags       = local.common_tags
}

resource "aws_db_parameter_group" "main" {
  name   = "${local.prefix}-postgres-${var.postgres_major_version}"
  family = "postgres${var.postgres_major_version}"
  tags   = local.common_tags
}

resource "aws_db_instance" "main" {
  identifier                      = "${local.prefix}-postgres"
  engine                          = "postgres"
  engine_version                  = var.postgres_engine_version != "" ? var.postgres_engine_version : null
  instance_class                  = var.postgres_instance_class
  allocated_storage               = var.postgres_allocated_storage_gib
  max_allocated_storage           = var.postgres_max_storage_gib
  storage_type                    = "gp3"
  storage_encrypted               = true
  kms_key_id                      = aws_kms_key.data.arn
  db_name                         = "physiong"
  username                        = "physiong_master"
  manage_master_user_password     = true
  db_subnet_group_name            = aws_db_subnet_group.main.name
  parameter_group_name            = aws_db_parameter_group.main.name
  vpc_security_group_ids          = [aws_security_group.postgres.id]
  publicly_accessible             = false
  multi_az                        = var.postgres_multi_az
  backup_retention_period         = var.postgres_backup_retention_days
  backup_window                   = "18:00-19:00"
  maintenance_window              = "sun:19:00-sun:20:00"
  auto_minor_version_upgrade      = true
  deletion_protection             = var.deletion_protection
  copy_tags_to_snapshot           = true
  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
  skip_final_snapshot             = false
  final_snapshot_identifier       = "${local.prefix}-final"
  apply_immediately               = false
  tags                            = local.common_tags
}

resource "aws_security_group" "redis" {
  name        = "${local.prefix}-redis"
  description = "Redis accepts TLS connections only from EKS worker nodes"
  vpc_id      = aws_vpc.main.id
  ingress {
    description     = "Redis TLS from EKS nodes"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_nodes.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = local.common_tags
}

resource "aws_elasticache_subnet_group" "main" {
  name       = "${local.prefix}-redis"
  subnet_ids = values(aws_subnet.data)[*].id
  tags       = local.common_tags
}

resource "random_password" "redis_auth" {
  length  = 48
  special = false
}

resource "aws_secretsmanager_secret" "redis_auth" {
  name                    = "${local.prefix}/redis/auth-token"
  description             = "Redis TLS AUTH token for the PhysioNG API"
  kms_key_id              = aws_kms_key.data.arn
  recovery_window_in_days = 30
  tags                    = local.common_tags
}

resource "aws_secretsmanager_secret_version" "redis_auth" {
  secret_id     = aws_secretsmanager_secret.redis_auth.id
  secret_string = random_password.redis_auth.result
}

resource "aws_elasticache_replication_group" "main" {
  replication_group_id       = "${local.prefix}-redis"
  description                = "Private PhysioNG cache and OTP rate-limit store"
  engine                     = "redis"
  engine_version             = var.redis_engine_version
  node_type                  = var.redis_node_type
  port                       = 6379
  parameter_group_name       = "default.redis7"
  num_cache_clusters         = var.redis_num_cache_nodes
  automatic_failover_enabled = var.redis_num_cache_nodes > 1
  multi_az_enabled           = var.redis_num_cache_nodes > 1
  subnet_group_name          = aws_elasticache_subnet_group.main.name
  security_group_ids         = [aws_security_group.redis.id]
  transit_encryption_enabled = true
  at_rest_encryption_enabled = true
  auth_token                 = random_password.redis_auth.result
  snapshot_retention_limit   = var.redis_snapshot_retention_days
  snapshot_window            = "17:00-18:00"
  maintenance_window         = "sun:18:00-sun:19:00"
  auto_minor_version_upgrade = true
  apply_immediately          = false
  tags                       = local.common_tags
  depends_on                 = [aws_secretsmanager_secret_version.redis_auth]
}

resource "aws_s3_bucket" "clinical_documents" {
  bucket        = "${var.name}-${var.environment}-${data.aws_caller_identity.current.account_id}-${var.aws_region}-clinical"
  force_destroy = var.s3_force_destroy
  tags          = merge(local.common_tags, { DataClassification = "sensitive-health-data" })
}

resource "aws_s3_bucket_public_access_block" "clinical_documents" {
  bucket                  = aws_s3_bucket.clinical_documents.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "clinical_documents" {
  bucket = aws_s3_bucket.clinical_documents.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "clinical_documents" {
  bucket = aws_s3_bucket.clinical_documents.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.data.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "clinical_documents" {
  bucket = aws_s3_bucket.clinical_documents.id
  rule {
    id     = "abort-incomplete-multipart-uploads"
    status = "Enabled"
    filter {}
    abort_incomplete_multipart_upload { days_after_initiation = 7 }
  }
}

resource "aws_s3_bucket_policy" "clinical_documents_tls_only" {
  bucket = aws_s3_bucket.clinical_documents.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.clinical_documents.arn, "${aws_s3_bucket.clinical_documents.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })
}
