terraform {
  # 1.10+ is what lets the S3 backend lock with a file (use_lockfile).
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # 6.x: any minor from 6.75 up, never 7.0 without a deliberate bump.
      version = "~> 6.75"
    }
  }

  # State lives in the bucket bootstrap/ created. Its name contains the AWS
  # account id, so it isn't written here; pass it in when you initialize:
  # terraform init -backend-config=../backend.hcl (see the root README.md).
  # The rest must be literals, because Terraform reads this block before it
  # evaluates variables or locals. Only the key differs between dev and prod.
  backend "s3" {
    key          = "prod/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true # a .tflock file next to the state; no DynamoDB table
  }
}
