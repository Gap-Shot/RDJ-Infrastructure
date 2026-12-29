# RDJ-Infrastructure

The Terraform backend for the RDJ app (and soon to be website): its AWS
setup, written as code.

## Layout

| Folder | What it holds |
|---|---|
| `bootstrap/` | The S3 bucket that stores Terraform state, and the roles GitHub Actions deploys with. Applied by hand; see [its README](bootstrap/README.md). |
| `envs/dev`, `envs/prod` | The two environments. Same code, separate state; what differs is in each `terraform.tfvars`. |
| `modules/guardrails` | An alerts topic per environment, plus the account-wide budget and cost anomaly detection. |
| `modules/domain` | A Route 53 hosted zone, and SES set up to send email from it. |
| `.github/workflows` | Plans every pull request, and applies what's merged. |

## How changes are deployed

1. Open a pull request. **Plan** checks the code and shows what would change
   in dev and prod.
2. Merge it. **Apply** updates dev, then waits.
3. Approve the prod deploy, and **Apply** updates prod.

GitHub signs in to AWS with short-lived tokens (OIDC), so no AWS keys are
stored anywhere. Pull requests can only read, deploys only work from `main`,
and pull requests from forks get no AWS access at all.

## Run it by hand

You need Terraform 1.10 or newer, AWS credentials (`AWS_PROFILE`), and the
state bucket from `bootstrap/`.

Two values are kept out of git. Set them once:

```bash
# The state bucket's name, which contains the AWS account id
echo "bucket = \"$(terraform -chdir=bootstrap output -raw state_bucket_name)\"" > envs/backend.hcl

# Where alerts are emailed
export TF_VAR_alert_email=you@example.com
```

Then, for either environment:

```bash
cd envs/dev
terraform init -backend-config=../backend.hcl
terraform plan
terraform apply
```
