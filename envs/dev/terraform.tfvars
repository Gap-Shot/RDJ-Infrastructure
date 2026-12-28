env = "dev"

# Sits under prod's domain. It goes live once prod's delegated_subdomains
# lists this zone's nameservers (terraform output nameservers).
domain_name = "dev.rdj.gapshot.com"

# The budget and Cost Anomaly Detection cover the whole account and live in
# prod, which outlasts dev. alert_email isn't here: see variables.tf.
create_account_resources = false
