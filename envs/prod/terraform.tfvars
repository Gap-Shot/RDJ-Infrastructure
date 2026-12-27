env = "prod"

# The spare domain until RDJ's own .com is bought; dev uses dev.<this domain>.
# Nothing reads it until step 4 (Route 53 and SES).
domain_name = "gapshot.com"

# Prod owns the account-wide budget and Cost Anomaly Detection, because it
# outlasts dev. They cover all spending in the account, dev's included.
# alert_email isn't here: see variables.tf.
create_account_resources = true
