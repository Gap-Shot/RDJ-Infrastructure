# bootstrap

Creates the two things the environments depend on: the S3 bucket that stores
their Terraform state, and the roles GitHub Actions uses to deploy them.

It's always applied by hand, never by a workflow, so the workflows can't
change their own access. Its own state stays local, in
`bootstrap/terraform.tfstate`, which git ignores.

## Run it

```bash
aws sso login --profile <your-profile>
export AWS_PROFILE=<your-profile>

cd bootstrap
terraform init
terraform plan      # in a new account: 14 to add, 0 to change, 0 to destroy
terraform apply
terraform plan      # done when this says "No changes"
```

The bucket is `rdj-tfstate-<account_id>-us-east-1-an`; `terraform output`
prints it. Each environment's backend uses it with key
`<env>/terraform.tfstate` and `use_lockfile = true`. The name contains the
account id, so it goes in `envs/backend.hcl`, which git ignores (see the
[root README](../README.md)).

## What it creates

| Resource | Why |
|---|---|
| `aws_s3_bucket` | In the account-regional namespace, so only this account can ever own the name. `prevent_destroy` blocks any plan that deletes it. |
| `aws_s3_bucket_versioning` | Every old state version is kept, so a bad apply can be rolled back. |
| `aws_s3_bucket_server_side_encryption_configuration` | SSE-S3 (free); SSE-C uploads refused. |
| `aws_s3_bucket_public_access_block` | All four settings on. |
| `aws_s3_bucket_ownership_controls` | ACLs off; only IAM and the bucket policy decide access. |
| `aws_s3_bucket_policy` | Denies any request that isn't HTTPS. |
| `aws_s3_bucket_lifecycle_configuration` | Old versions expire after 90 days; leftover lock-file delete markers and unfinished uploads get cleaned up. |
| `aws_iam_openid_connect_provider` | Tells AWS to trust tokens signed by GitHub, so no AWS keys are stored there. |
| `aws_iam_role` `rdj-github-plan` | Read-only. For pull requests in this repo (not from forks). |
| `aws_iam_role` `rdj-github-apply-dev`, `-prod` | Deploy one environment each, from `main` only. No IAM access. |

When an environment starts using a new AWS service, add it in `github.tf` and
apply this folder before merging, or the workflows will be refused.

## If the local state file is lost

Nothing in AWS is affected. Bring the bucket back under Terraform with an `import`
block (then `terraform plan` and `apply`):

```hcl
import {
  to = aws_s3_bucket.state
  id = "rdj-tfstate-<account_id>-us-east-1-an"
}
```

Repeat for the other bucket resources, which use the same bucket name as
their id. The roles import by role name, their policies by
`<role>:<policy>`, and the GitHub provider by its ARN.
