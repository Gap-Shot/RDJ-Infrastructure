env = "prod"

# A subdomain of a spare domain, until RDJ's own .com is bought. gapshot.com
# itself stays at GoDaddy, which redirects it to Twitch; GoDaddy only needs NS
# records for "rdj" pointing at this zone. dev uses dev.<this domain>.
domain_name = "rdj.gapshot.com"

# dev.rdj.gapshot.com has its own zone, managed by envs/dev. These are that
# zone's nameservers (terraform output nameservers in envs/dev). Update them
# if dev's zone is ever recreated.
delegated_subdomains = {
  dev = [
    "ns-1133.awsdns-13.org",
    "ns-1675.awsdns-17.co.uk",
    "ns-225.awsdns-28.com",
    "ns-872.awsdns-45.net",
  ]
}

# Prod owns the account-wide budget and Cost Anomaly Detection, because it
# outlasts dev. They cover all spending in the account, dev's included.
# alert_email isn't here: see variables.tf.
create_account_resources = true
