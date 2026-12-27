env = "dev"

# The spare domain until RDJ's own .com is bought; dev uses dev.<this domain>.
# Nothing reads it until step 4 (Route 53 and SES).
domain_name = "dev.gapshot.com"

# The budget and Cost Anomaly Detection cover the whole account and live in
# prod, which outlasts dev. alert_email isn't here: see variables.tf.
create_account_resources = false
