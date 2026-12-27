terraform {
  # 1.10+ is what lets the S3 backend lock with a file (use_lockfile) in envs/.
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # 6.x: any minor from 6.75 up, never 7.0 without a deliberate bump.
      version = "~> 6.75"
    }
  }

  # No backend block: this folder keeps its state on your machine
  # (bootstrap/terraform.tfstate). It creates the bucket every other
  # folder's backend uses, so it can't store its state there first.
}
