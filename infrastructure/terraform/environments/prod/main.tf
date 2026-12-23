terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.6, < 4.0"
    }
  }
  backend "s3" {}
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Product     = "PhysioNG"
      Environment = "prod"
      ManagedBy   = "Terraform"
      DataClass   = "sensitive-health-data"
    }
  }
}

module "platform" {
  source = "../../modules/aws-saas"

  environment                    = "prod"
  aws_region                     = var.aws_region
  kubernetes_version             = var.kubernetes_version
  cluster_admin_role_arn         = var.cluster_admin_role_arn
  cluster_public_access_cidrs    = var.cluster_public_access_cidrs
  node_instance_types            = ["m7i.large"]
  node_min_size                  = 3
  node_desired_size              = 3
  node_max_size                  = 12
  postgres_instance_class        = "db.t4g.medium"
  postgres_multi_az              = true
  postgres_backup_retention_days = 35
  postgres_allocated_storage_gib = 100
  postgres_max_storage_gib       = 1000
  redis_node_type                = "cache.r7g.large"
  redis_num_cache_nodes          = 2
  redis_snapshot_retention_days  = 14
  deletion_protection            = true
  tags = {
    Owner = "platform-engineering"
  }
}
