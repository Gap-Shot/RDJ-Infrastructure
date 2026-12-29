# Credentials come from the environment: set AWS_PROFILE before you run this.
# GitHub Actions only checks this folder's syntax; it never applies it.
provider "aws" {
  region = var.aws_region

  # Added to every resource this provider creates.
  default_tags {
    tags = {
      project    = "rdj"
      env        = "shared" # everything in here serves dev and prod
      managed_by = "terraform"
    }
  }
}
