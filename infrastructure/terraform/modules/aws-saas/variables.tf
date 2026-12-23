variable "name" {
  description = "Short, stable product/environment prefix used for AWS names."
  type        = string
  default     = "physiong"
}

variable "environment" {
  description = "Deployment environment name."
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging, or prod."
  }
}

variable "aws_region" {
  description = "AWS region for this isolated environment. Choose regions according to tenant data residency."
  type        = string
}

variable "vpc_cidr" {
  description = "Private IPv4 CIDR reserved for the environment VPC."
  type        = string
  default     = "10.40.0.0/16"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes minor version; set to a currently supported version in the selected region."
  type        = string
}

variable "cluster_admin_role_arn" {
  description = "IAM role ARN granted EKS cluster-admin through an EKS access entry. Use an IAM Identity Center role, never a personal access key."
  type        = string
}

variable "cluster_public_access_cidrs" {
  description = "Operator egress CIDRs allowed to reach the EKS public endpoint. Include the office/VPN /32 values only."
  type        = list(string)
  validation {
    condition     = length(var.cluster_public_access_cidrs) > 0
    error_message = "Set one or more restricted operator CIDRs before planning EKS."
  }
}

variable "node_instance_types" {
  description = "EC2 instance types for the EKS managed node group."
  type        = list(string)
  default     = ["t3.large"]
}

variable "node_min_size" {
  type    = number
  default = 2
}
variable "node_desired_size" {
  type    = number
  default = 2
}
variable "node_max_size" {
  type    = number
  default = 5
}

variable "postgres_instance_class" {
  type    = string
  default = "db.t4g.medium"
}
variable "postgres_engine_version" {
  description = "Optional exact RDS PostgreSQL engine version. Empty lets RDS select the current version in the configured major family."
  type        = string
  default     = ""
}
variable "postgres_major_version" {
  description = "RDS PostgreSQL parameter group major family."
  type        = string
  default     = "16"
}
variable "postgres_multi_az" {
  type    = bool
  default = true
}
variable "postgres_backup_retention_days" {
  type    = number
  default = 30
}
variable "postgres_allocated_storage_gib" {
  type    = number
  default = 50
}
variable "postgres_max_storage_gib" {
  type    = number
  default = 200
}
variable "deletion_protection" {
  description = "Protect persistent data resources from accidental deletion."
  type        = bool
  default     = true
}

variable "redis_node_type" {
  type    = string
  default = "cache.t4g.small"
}
variable "redis_num_cache_nodes" {
  description = "One node for development; two or more for Redis replication group failover."
  type        = number
  default     = 2
}
variable "redis_engine_version" {
  type    = string
  default = "7.1"
}
variable "redis_snapshot_retention_days" {
  type    = number
  default = 7
}
variable "s3_force_destroy" {
  description = "Only enable for disposable development buckets. Never enable for production clinical documents."
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
