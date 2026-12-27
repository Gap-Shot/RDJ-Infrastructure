# Credentials come from the environment: run with AWS_PROFILE=rdj locally.
# There's no profile here so the same code also works in CI, where GitHub
# Actions supplies credentials through OIDC.
provider "aws" {
  region = var.aws_region

  # Added to every resource this provider creates.
  default_tags {
    tags = {
      project    = "rdj"
      env        = "shared" # the state bucket serves dev and prod
      managed_by = "terraform"
    }
  }
}
