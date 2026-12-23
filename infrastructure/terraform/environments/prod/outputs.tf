output "eks_cluster_name" { value = module.platform.eks_cluster_name }
output "eks_cluster_endpoint" { value = module.platform.eks_cluster_endpoint }
output "vpc_id" { value = module.platform.vpc_id }
output "postgres_address" { value = module.platform.postgres_address }
output "postgres_master_secret_arn" { value = module.platform.postgres_master_secret_arn }
output "redis_primary_endpoint" { value = module.platform.redis_primary_endpoint }
output "redis_auth_secret_arn" { value = module.platform.redis_auth_secret_arn }
output "clinical_documents_bucket" { value = module.platform.clinical_documents_bucket }
