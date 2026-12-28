output "env" {
  description = "Which environment this state belongs to."
  value       = var.env
}

output "aws_region" {
  description = "Region this environment runs in."
  value       = var.aws_region
}

output "account_id" {
  description = "AWS account Terraform ran against."
  value       = data.aws_caller_identity.current.account_id
}

output "alerts_topic_arn" {
  description = "This environment's alerts topic. Test it with aws sns publish."
  value       = module.guardrails.alerts_topic_arn
}

output "nameservers" {
  description = "Point the registrar (or the parent zone) at these."
  value       = module.domain.nameservers
}

output "sender_address" {
  description = "Address this environment's emails come from."
  value       = module.domain.sender_address
}
