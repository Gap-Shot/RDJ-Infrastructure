# Lets GitHub Actions use AWS with no stored keys. GitHub gives each workflow
# job a short-lived signed token saying which repo, branch and environment
# it's running for. AWS checks the token and, if a role below trusts it,
# hands back credentials that last an hour.
#
# This lives in bootstrap/ because bootstrap/ is applied by hand: the
# workflows can't change their own access.

locals {
  github_token_issuer = "token.actions.githubusercontent.com"

  # The AWS services each environment uses, and so the only ones its deploys
  # can touch. IAM isn't here, so a deploy can't give itself more access.
  # When a later phase needs another service, add it here (and to the plan
  # role's read list below), then apply bootstrap/ by hand.
  deploy_services = {
    dev = ["route53", "ses", "sns"]
    # Prod also owns the account-wide budget and Cost Anomaly Detection.
    prod = ["budgets", "ce", "route53", "ses", "sns"]
  }
}

# "Trust tokens signed by GitHub." An account can only have one of these per
# issuer. On its own it grants nothing: each role decides which tokens it
# accepts.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://${local.github_token_issuer}"
  client_id_list = ["sts.amazonaws.com"] # who the token is meant for (its "aud")
}

# ---------------------------------------------------------------------------
# Plan role: used on pull requests. Reads everything, changes nothing.
# ---------------------------------------------------------------------------

resource "aws_iam_role" "github_plan" {
  name               = "rdj-github-plan"
  description        = "GitHub Actions: terraform plan on pull requests (read-only)"
  assume_role_policy = data.aws_iam_policy_document.github_plan_trust.json
}

# Who can use it: pull request jobs in this repo. GitHub doesn't give tokens
# to pull requests from forks, so strangers can't get this far.
data "aws_iam_policy_document" "github_plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_token_issuer}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_token_issuer}:sub"
      values   = ["repo:${var.github_repo}:pull_request"]
    }
  }
}

resource "aws_iam_role_policy" "github_plan" {
  name   = "terraform-plan"
  role   = aws_iam_role.github_plan.name
  policy = data.aws_iam_policy_document.github_plan.json
}

data "aws_iam_policy_document" "github_plan" {
  statement {
    sid = "ReadResources"
    actions = [
      "budgets:ListTagsForResource",
      "budgets:ViewBudget",
      "ce:GetAnomalyMonitors",
      "ce:GetAnomalySubscriptions",
      "ce:ListTagsForResource",
      "route53:Get*",
      "route53:List*",
      "ses:Get*",
      "ses:List*",
      "sns:Get*",
      "sns:List*",
    ]
    resources = ["*"]
  }

  statement {
    sid       = "FindState"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  # No write access, so plans run with -lock=false: locking writes a file.
  statement {
    sid     = "ReadState"
    actions = ["s3:GetObject"]
    resources = [
      for env in keys(local.deploy_services) : "${aws_s3_bucket.state.arn}/${env}/terraform.tfstate"
    ]
  }
}

# ---------------------------------------------------------------------------
# Apply roles: one per environment, used after a merge to main.
# for_each makes one of each resource below for dev and one for prod.
# ---------------------------------------------------------------------------

resource "aws_iam_role" "github_apply" {
  for_each = local.deploy_services

  name               = "rdj-github-apply-${each.key}"
  description        = "GitHub Actions: terraform apply for ${each.key}, from main only"
  assume_role_policy = data.aws_iam_policy_document.github_apply_trust[each.key].json
}

# Who can use it: jobs in this repo that run in the matching GitHub
# environment, from main. The prod environment waits for a person to approve
# before its job starts, so nothing gets a prod token without approval.
data "aws_iam_policy_document" "github_apply_trust" {
  for_each = local.deploy_services

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_token_issuer}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_token_issuer}:sub"
      values   = ["repo:${var.github_repo}:environment:${each.key}"]
    }

    # GitHub's environment settings also limit deploys to main. This makes
    # AWS check it too, in case those settings are ever changed.
    condition {
      test     = "StringEquals"
      variable = "${local.github_token_issuer}:ref"
      values   = ["refs/heads/main"]
    }
  }
}

resource "aws_iam_role_policy" "github_apply" {
  for_each = local.deploy_services

  name   = "terraform-apply"
  role   = aws_iam_role.github_apply[each.key].name
  policy = data.aws_iam_policy_document.github_apply[each.key].json
}

data "aws_iam_policy_document" "github_apply" {
  for_each = local.deploy_services

  # Broad within each service to start with, to be narrowed as the
  # environments settle. Dev and prod share one account, so this doesn't stop
  # a dev deploy from reaching prod's DNS zone. State below is kept apart.
  statement {
    sid       = "ManageResources"
    actions   = [for service in each.value : "${service}:*"]
    resources = ["*"]
  }

  statement {
    sid       = "FindState"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  # Its own environment's state only. No delete: old versions stay in the
  # bucket, and nothing here ever needs to remove a state file.
  statement {
    sid       = "UpdateState"
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = ["${aws_s3_bucket.state.arn}/${each.key}/terraform.tfstate"]
  }

  # The lock file is created before an apply and deleted after it.
  statement {
    sid       = "LockState"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/${each.key}/terraform.tfstate.tflock"]
  }
}
