# This name goes in envs/backend.hcl, which git ignores (see the root README).
output "state_bucket_name" {
  description = "Name of the Terraform state bucket."
  value       = aws_s3_bucket.state.bucket
}

output "state_bucket_arn" {
  description = "ARN of the state bucket, for the GitHub deploy role's permissions."
  value       = aws_s3_bucket.state.arn
}

output "state_bucket_region" {
  description = "Region of the state bucket."
  value       = var.aws_region
}
