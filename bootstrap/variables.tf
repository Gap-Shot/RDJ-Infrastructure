variable "aws_region" {
  description = "Region for the state bucket. RDJ runs everything in us-east-1."
  type        = string
  default     = "us-east-1"
}

# How GitHub names this repo in its tokens. The numbers are permanent ids, so
# if the name were ever freed and taken by someone else, their repo still
# wouldn't match. To look it up:
# gh api repos/Gap-Shot/RDJ-Infrastructure/actions/oidc/customization/sub
variable "github_repo" {
  description = "The repo whose workflows may use the GitHub roles, as owner@id/repo@id."
  type        = string
  default     = "Gap-Shot@48000767/RDJ-Infrastructure@1516833107"
}
