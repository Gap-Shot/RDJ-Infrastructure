# bootstrap

Creates the S3 bucket that stores Terraform state for `envs/dev` and
`envs/prod`. Run it once per AWS account. Its own state stays local, in
`bootstrap/terraform.tfstate`, which git ignores.

## Run it

```bash
aws sso login --profile <your-profile>
export AWS_PROFILE=<your-profile>

cd bootstrap
terraform init
terraform plan      # expect 7 to add, 0 to change, 0 to destroy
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

## If the local state file is lost

The bucket is unaffected. Bring it back under Terraform with an `import`
block (then `terraform plan` and `apply`):

```hcl
import {
  to = aws_s3_bucket.state
  id = "rdj-tfstate-<account_id>-us-east-1-an"
}
```

Repeat for the other resources, which use the same bucket name as their id.
