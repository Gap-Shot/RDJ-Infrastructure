output "zone_id" {
  description = "Hosted zone ID. Later modules add their records here."
  value       = aws_route53_zone.main.zone_id
}

output "nameservers" {
  description = "The zone's nameservers. The registrar or parent zone must point at these."
  value       = aws_route53_zone.main.name_servers
}

output "ses_identity_arn" {
  description = "ARN of the SES identity. Cognito and the Lambdas that send email need it."
  value       = aws_sesv2_email_identity.domain.arn
}

# Built from the identity, not the variable, so anything using the address
# waits for the identity to exist.
output "sender_address" {
  description = "Address RDJ's emails come from. It can send but has no inbox."
  value       = "no-reply@${aws_sesv2_email_identity.domain.email_identity}"
}
