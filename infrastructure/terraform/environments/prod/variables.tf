variable "aws_region" {
  type        = string
  description = "AWS region for this production data-residency boundary."
  default     = "ap-south-1"
}

variable "kubernetes_version" {
  type        = string
  description = "EKS version currently offered in the selected region."
}

variable "cluster_admin_role_arn" {
  type        = string
  description = "IAM Identity Center role allowed to administer the EKS cluster."
}

variable "cluster_public_access_cidrs" {
  type        = list(string)
  description = "Restricted operator VPN/office egress CIDRs for EKS API access."
  validation {
    condition     = length(var.cluster_public_access_cidrs) > 0 && alltrue([for cidr in var.cluster_public_access_cidrs : cidr != "0.0.0.0/0" && cidr != "::/0"])
    error_message = "Set restricted operator CIDRs; the production EKS API must not allow 0.0.0.0/0."
  }
}
