# ---------------------------------------------------------------------------
# DNS: the hosted zone. Every record below goes into it.
# ---------------------------------------------------------------------------

# Creating a zone doesn't make it live. The internet only asks it once the
# parent (the registrar, or the parent domain's zone) points at its four
# nameservers. A recreated zone gets different nameservers, so destroying it
# means repeating that step.
resource "aws_route53_zone" "main" {
  name    = var.domain_name
  comment = "Managed by Terraform (rdj-infra)"
}

# Hands a subdomain over to its own zone. One record per map entry; an empty
# map creates none. for_each names each one by its key: this["dev"].
resource "aws_route53_record" "delegation" {
  for_each = var.delegated_subdomains

  zone_id = aws_route53_zone.main.zone_id
  name    = "${each.key}.${var.domain_name}"
  type    = "NS"
  ttl     = 300
  records = each.value
}

# ---------------------------------------------------------------------------
# SES: permission to send email as this domain.
# ---------------------------------------------------------------------------

data "aws_region" "current" {}

# "I want to send as this domain." SES answers with three DKIM tokens and
# waits to see them in DNS, which proves the domain is ours.
resource "aws_sesv2_email_identity" "domain" {
  email_identity = var.domain_name

  dkim_signing_attributes {
    next_signing_key_length = "RSA_2048_BIT"
  }
}

# DKIM: publishes the keys inboxes use to check each email's signature.
# This uses count, not for_each, because for_each needs its keys at plan
# time and SES only makes the tokens during apply. There are always three.
resource "aws_route53_record" "dkim" {
  count = 3

  zone_id = aws_route53_zone.main.zone_id
  name    = "${aws_sesv2_email_identity.domain.dkim_signing_attributes[0].tokens[count.index]}._domainkey.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = ["${aws_sesv2_email_identity.domain.dkim_signing_attributes[0].tokens[count.index]}.dkim.amazonses.com"]
}

# ---------------------------------------------------------------------------
# MAIL FROM: the hidden return address, where bounces go. Without this it's
# amazonses.com; with it, SPF passes for our own domain.
# ---------------------------------------------------------------------------

resource "aws_sesv2_email_identity_mail_from_attributes" "domain" {
  email_identity   = aws_sesv2_email_identity.domain.email_identity
  mail_from_domain = "mail.${var.domain_name}"

  # If the MX record is missing, fall back to amazonses.com and still send.
  behavior_on_mx_failure = "USE_DEFAULT_VALUE"
}

# Bounces to mail.<domain> go back to SES.
resource "aws_route53_record" "mail_from_mx" {
  zone_id = aws_route53_zone.main.zone_id
  name    = aws_sesv2_email_identity_mail_from_attributes.domain.mail_from_domain
  type    = "MX"
  ttl     = 300
  records = ["10 feedback-smtp.${data.aws_region.current.region}.amazonses.com"]
}

# SPF: only SES may send for mail.<domain>.
resource "aws_route53_record" "mail_from_spf" {
  zone_id = aws_route53_zone.main.zone_id
  name    = aws_sesv2_email_identity_mail_from_attributes.domain.mail_from_domain
  type    = "TXT"
  ttl     = 300
  records = ["v=spf1 include:amazonses.com ~all"]
}

# ---------------------------------------------------------------------------
# DMARC: what inboxes should do with email that fails DKIM and SPF.
# p=none means "deliver it anyway". Tighten to quarantine, then reject, once
# real email is known to pass.
# ---------------------------------------------------------------------------

resource "aws_route53_record" "dmarc" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "_dmarc.${var.domain_name}"
  type    = "TXT"
  ttl     = 300
  records = ["v=DMARC1; p=none;"]
}
