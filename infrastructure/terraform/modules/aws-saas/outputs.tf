output "vpc_id" {
  description = "Environment VPC ID."
  value       = aws_vpc.main.id
}

output "private_application_subnet_ids" {
  description = "Private EKS application subnet IDs."
  value       = values(aws_subnet.application)[*].id
}

output "private_data_subnet_ids" {
  description = "Isolated database and Redis subnet IDs."
  value       = values(aws_subnet.data)[*].id
}

output "eks_cluster_name" {
  value = aws_eks_cluster.main.name
}

output "eks_cluster_endpoint" {
  value = aws_eks_cluster.main.endpoint
}

output "eks_cluster_certificate_authority_data" {
  value     = aws_eks_cluster.main.certificate_authority[0].data
  sensitive = true
}

output "postgres_address" {
  description = "Private RDS endpoint; database credentials remain managed by RDS/Secrets Manager."
  value       = aws_db_instance.main.address
}

output "postgres_master_secret_arn" {
  description = "RDS-managed master secret ARN. Create a separate least-privilege app role before API deployment."
  value       = aws_db_instance.main.master_user_secret[0].secret_arn
}

output "redis_primary_endpoint" {
  value = aws_elasticache_replication_group.main.primary_endpoint_address
}

output "redis_auth_secret_arn" {
  value = aws_secretsmanager_secret.redis_auth.arn
}

output "clinical_documents_bucket" {
  value = aws_s3_bucket.clinical_documents.bucket
}

output "kms_key_arn" {
  value = aws_kms_key.data.arn
}
