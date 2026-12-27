# Credentials come from the environment: AWS_PROFILE locally (after
# aws sso login), OIDC in GitHub Actions later. There's no profile here so
# the same code works in both places.
provider "aws" {
  region = var.aws_region

  # Added to every resource this provider creates. env comes from
  # terraform.tfvars, so this file is identical in envs/dev.
  default_tags {
    tags = {
      project    = "rdj"
      env        = var.env
      managed_by = "terraform"
    }
  }
}
