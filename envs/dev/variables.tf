variable "aws_region" {
  description = "Region for this environment. RDJ runs everything in us-east-1."
  type        = string
  default     = "us-east-1"
}

# No defaults below on purpose: a value missing from terraform.tfvars makes
# Terraform stop and ask, instead of quietly using the wrong one.

variable "env" {
  description = "Environment name (dev or prod), used in tags and resource names."
  type        = string
}

variable "domain_name" {
  description = "Domain this environment's DNS and email are built from (step 4)."
  type        = string
}

# Kept out of terraform.tfvars so the address never lands in git: set it in
# your shell with export TF_VAR_alert_email=you@example.com (in CI, later, a
# GitHub secret). If it isn't set, Terraform stops and asks for it.
variable "alert_email" {
  description = "Where alerts, budget warnings and cost anomalies are emailed."
  type        = string
  sensitive   = true # plans print "(sensitive value)", so CI logs stay clean
}

variable "create_account_resources" {
  description = "Whether this environment owns the account-wide budget and Cost Anomaly Detection. True in prod only."
  type        = bool
}

# This one has a default because most environments delegate nothing.
variable "delegated_subdomains" {
  description = "Subdomains of domain_name with their own hosted zone: label => nameservers."
  type        = map(list(string))
  default     = {}
}
