# The S3 bucket that holds Terraform state for envs/dev and envs/prod
# (keys dev/terraform.tfstate and prod/terraform.tfstate).

# Who am I signed in as? Used for the account id in the bucket name.
data "aws_caller_identity" "current" {}

locals {
  # Account-regional namespace: names ending in -<account_id>-<region>-an can
  # only ever be created by this account, so nobody else can claim the name
  # (for example after a delete). Gives rdj-tfstate-<account_id>-us-east-1-an.
  state_bucket_name = "rdj-tfstate-${data.aws_caller_identity.current.account_id}-${var.aws_region}-an"
}

resource "aws_s3_bucket" "state" {
  bucket           = local.state_bucket_name
  bucket_namespace = "account-regional"

  # Refuse any plan that would delete this bucket. Losing it loses the
  # state for every environment.
  lifecycle {
    prevent_destroy = true
  }
}

# Keep every old version of each state file, so a bad apply can be rolled back.
resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt at rest with S3-managed keys (SSE-S3): free, unlike a
# customer-managed KMS key ($1 a month each).
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }

    # Refuse uploads that bring their own key (SSE-C). New buckets block it by
    # default now; saying so here makes it visible in the code.
    blocked_encryption_types = ["SSE-C"]
  }
}

# All four Block Public Access settings on: no public ACLs or public bucket
# policies, now or later.
resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

# ACLs off: the bucket owner owns every object and access is decided by IAM
# and the bucket policy only. (The default for new buckets, stated here.)
resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Deny any request that isn't over HTTPS, whoever makes it.
data "aws_iam_policy_document" "state" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    resources = [
      aws_s3_bucket.state.arn,
      "${aws_s3_bucket.state.arn}/*",
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket = aws_s3_bucket.state.id
  policy = data.aws_iam_policy_document.state.json

  # S3 rejects a bucket policy and a public access block changing at the
  # same moment, so apply this one after it.
  depends_on = [aws_s3_bucket_public_access_block.state]
}

# Not on the Phase 1 checklist; housekeeping for the versioned bucket.
# Every plan/apply writes and deletes a .tflock file, and every apply leaves
# an old state version, so without this both pile up forever.
resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    id     = "expire-old-versions"
    status = "Enabled"

    filter {} # every object in the bucket

    # Old state versions stay restorable for 90 days.
    noncurrent_version_expiration {
      noncurrent_days = 90
    }

    # Clean up delete markers once nothing is left behind them.
    expiration {
      expired_object_delete_marker = true
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  # Lifecycle rules on a versioned bucket need versioning switched on first.
  depends_on = [aws_s3_bucket_versioning.state]
}
