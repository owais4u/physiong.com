# PhysioNG AWS Terraform foundation

This stack provisions the AWS foundation for the containerized SaaS API and portals:

- An isolated VPC with public load-balancer subnets, private EKS application subnets, and private data subnets.
- Amazon EKS control plane and managed EC2 node group. The public Kubernetes endpoint is restricted to operator CIDRs; private endpoint access is enabled.
- Private RDS for PostgreSQL with encryption, automated backups, Multi-AZ production configuration, and an AWS-managed master credential in Secrets Manager.
- Private ElastiCache for Redis with TLS, AUTH, at-rest encryption, and snapshots. The generated AUTH token is also stored in Secrets Manager.
- Versioned, private S3 storage for clinical attachments, encrypted with a customer-managed KMS key and guarded by a TLS-only bucket policy.
- KMS encryption, EKS audit/control-plane logs, environment tags, and development/production sizing.

The web frontend remains on Vercel. DNS is managed in Hostinger, so this code does not create or change DNS records. Terraform plans propose cloud changes; no `apply` is run by this repository's deployment scripts.

## Layout

```text
infrastructure/terraform/
├── modules/aws-saas/        # Reusable network, EKS, data and storage resources
├── environments/dev/        # Lower-cost development foundation
├── environments/prod/       # Multi-AZ production foundation
└── backend.hcl.example      # S3 backend settings to copy outside Git
```

Use a separate Terraform root and state key for every environment and data-residency region. Create independent reviewed environment roots for India and other regions; do not move tenant data across regions implicitly.

## Prerequisites

- Terraform 1.10 or later and AWS provider 6.x.
- AWS CLI configured with IAM Identity Center or role-based credentials. Do not use long-lived IAM user keys.
- An AWS account and region approved for tenant data residency.
- A dedicated, versioned, encrypted S3 bucket for Terraform state. Block public access and restrict read/write/lock access to the infrastructure role. Terraform state contains sensitive generated values.
- The caller's IAM Identity Center role ARN and restricted VPN/office egress CIDR(s).
- Review of regional service and instance availability, quotas, recovery targets, retention, and monthly cost.

Example state bucket bootstrap (replace the account ID and bucket name):

```bash
aws s3api create-bucket \
  --bucket physiong-terraform-state-ACCOUNT_ID-ap-south-1 \
  --region ap-south-1 \
  --create-bucket-configuration LocationConstraint=ap-south-1

aws s3api put-public-access-block \
  --bucket physiong-terraform-state-ACCOUNT_ID-ap-south-1 \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

aws s3api put-bucket-versioning \
  --bucket physiong-terraform-state-ACCOUNT_ID-ap-south-1 \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption \
  --bucket physiong-terraform-state-ACCOUNT_ID-ap-south-1 \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"aws:kms"},"BucketKeyEnabled":true}]}'
```

Also apply an S3 policy that denies non-TLS access and limits the bucket to the Terraform operator role. S3 native lock files are enabled with `use_lockfile`; do not disable locking.

## Configure and plan development

From the repository root:

```bash
aws sso login --profile physiong-platform
cp infrastructure/terraform/backend.hcl.example infrastructure/terraform/backend.hcl
cp infrastructure/terraform/environments/dev/terraform.tfvars.example infrastructure/terraform/environments/dev/terraform.tfvars
```

Edit the ignored copies: enter the actual state bucket, use `physiong/dev/ap-south-1/platform.tfstate` as the state key, and replace the example IAM role ARN and CIDR. Confirm the Kubernetes version is offered in the selected region.

```bash
cd infrastructure/terraform/environments/dev
terraform init -backend-config=../../backend.hcl
terraform fmt -recursive
terraform validate
terraform plan -out=dev.tfplan
```

Review the saved plan, resource count, CIDRs, instance sizes, and AWS charges before any apply. Treat plan files as sensitive and never commit them.

## Production

Production uses a separate state key and must be reviewed by the infrastructure owner:

```bash
cp infrastructure/terraform/environments/prod/terraform.tfvars.example infrastructure/terraform/environments/prod/terraform.tfvars
cd infrastructure/terraform/environments/prod
terraform init -backend-config=../../backend.hcl
terraform fmt -recursive
terraform validate
terraform plan -out=prod.tfplan
```

Use a dedicated production AWS role and state key such as `physiong/prod/ap-south-1/platform.tfstate`. Production defaults include Multi-AZ PostgreSQL, two-node Redis replication, two NAT gateways, 35-day RDS backup retention, 14-day Redis snapshots, deletion protection, and a multi-node EKS pool. These resources incur material charges; check live AWS pricing for the target region and workload.

## Work required before API release

This is a cloud foundation, not a complete production release. After an approved apply:

1. Add `api.physiong.com` DNS in Hostinger to the public load balancer created by the approved AWS Load Balancer Controller setup. Configure TLS and the application's ingress. The current Kubernetes ingress uses NGINX/cert-manager conventions; choose and configure the production ingress controller before exposure.
2. Install approved EKS add-ons and platform controllers for load balancing, metrics, secrets delivery, network policy, and observability. Keep the Kubernetes API allow-list restricted.
3. Create the least-privilege `physiong_app` PostgreSQL role and apply reviewed migrations from a private in-cluster job. The RDS master secret is an administrator credential; do not use it as the API runtime credential.
4. Provision API Kubernetes secrets from AWS Secrets Manager using an approved External Secrets/CSI integration. Supply the app database URL, Redis endpoint/password, JWT signing key, and Resend and/or Twilio Verify credentials. Provider credentials are not generated or stored by Terraform.
5. Bind API workloads to the private S3 bucket with a least-privilege IAM role. Enforce tenant-scoped access and add malware scanning and retention controls before storing clinical files.
6. Configure Vercel `API_INTERNAL_URL` (or `API_BASE_URL`) to the verified HTTPS API origin, set the public app's canonical URL, redeploy, then verify OTP start/verify and protected portal access.
7. Confirm restore procedures for PostgreSQL, Redis, object storage, and Terraform state. Schedule a restore exercise before handling real patient data.

Never expose PostgreSQL, Redis, or the Terraform state bucket publicly. RDS master credentials and the generated Redis AUTH token exist in remote Terraform state; restrict access and enable state encryption/versioning. Avoid outputs, debug logs, or shell history containing secret values.

## Cost and recovery notes

EKS control plane, worker EC2, RDS, ElastiCache, NAT gateways, KMS, logging, storage, backups, and egress are chargeable. Development still creates paid services. This configuration is a starting point, not a quote or compliance certification. Choose RTO/RPO, cross-region recovery, point-in-time retention, backup copies, clinical record retention, and regional isolation with product/security owners before production provisioning. The production resources currently remain in one region and do not provide cross-region disaster recovery.
