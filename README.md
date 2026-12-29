# RDJ-Infrastructure

The Terraform backend for the RDJ app (and soon to be website): its AWS
setup, written as code.

## Layout

| Folder | What it holds |
|---|---|
| `bootstrap/` | The S3 bucket that stores Terraform state. Run once per AWS account; see [its README](bootstrap/README.md). |
| `envs/dev`, `envs/prod` | The two environments. Same code, separate state; what differs is in each `terraform.tfvars`. |
| `modules/guardrails` | An alerts topic per environment, plus the account-wide budget and cost anomaly detection. |
| `modules/domain` | A Route 53 hosted zone, and SES set up to send email from it. |

## Run it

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
