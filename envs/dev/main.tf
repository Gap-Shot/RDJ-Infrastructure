# This file calls the modules in modules/. It's the same in envs/dev and
# envs/prod: what differs between them comes from terraform.tfvars.

# Which account are these credentials for? Shown as an output, as a check
# that AWS_PROFILE points where you expect before anything gets created.
data "aws_caller_identity" "current" {}

# Step 3: the alerts topic, plus (in prod only) the account-wide budget and
# Cost Anomaly Detection.
module "guardrails" {
  source = "../../modules/guardrails"

  env                      = var.env
  alert_email              = var.alert_email
  create_account_resources = var.create_account_resources
}

# Step 4: the domain's DNS zone, and SES set up to send email from it.
module "domain" {
  source = "../../modules/domain"

  domain_name          = var.domain_name
  delegated_subdomains = var.delegated_subdomains
}
