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
      Product   = "PhysioNG"
      ManagedBy = "Terraform"
    }
  }
}

module "platform" {
  source = "../../modules/aws-saas"

  environment                    = "dev"
  aws_region                     = var.aws_region
  kubernetes_version             = var.kubernetes_version
  cluster_admin_role_arn         = var.cluster_admin_role_arn
  cluster_public_access_cidrs    = var.cluster_public_access_cidrs
  node_instance_types            = ["t3.medium"]
  node_min_size                  = 2
  node_desired_size              = 2
  node_max_size                  = 4
  postgres_instance_class        = "db.t4g.micro"
  postgres_multi_az              = false
  postgres_backup_retention_days = 7
  postgres_allocated_storage_gib = 20
  postgres_max_storage_gib       = 100
  redis_node_type                = "cache.t4g.micro"
  redis_num_cache_nodes          = 1
  redis_snapshot_retention_days  = 1
  deletion_protection            = false
  tags = {
    Owner = "platform-engineering"
  }
}
