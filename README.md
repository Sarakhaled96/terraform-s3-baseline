# terraform-s3-baseline

A small Terraform project that creates one S3 bucket with the settings I would want on any bucket by default: private, versioned, encrypted, owned by the bucket owner, and with incomplete multipart uploads cleaned up automatically.

It is deliberately tiny. The point is to show how a bucket is put together in Terraform today, with the settings that used to live on the bucket resource now split across their own resources.

## What it creates

| Resource | Why it is there |
| --- | --- |
| `aws_s3_bucket` | The bucket itself, named `<project_name>-<environment>-<random suffix>` so the name is globally unique |
| `aws_s3_bucket_versioning` | Keeps previous versions, so an overwrite or delete is recoverable |
| `aws_s3_bucket_server_side_encryption_configuration` | Encrypts objects at rest with SSE-S3 (AES256), with a bucket key to cut KMS request overhead |
| `aws_s3_bucket_public_access_block` | Blocks public ACLs and public bucket policies, and ignores any ACL that tries to make an object public |
| `aws_s3_bucket_ownership_controls` | `BucketOwnerEnforced`, which disables ACLs and makes the bucket owner own every object |
| `aws_s3_bucket_lifecycle_configuration` | Aborts incomplete multipart uploads after 7 days, so half-finished uploads stop costing money |

## Requirements

- Terraform 1.5 or newer
- AWS credentials with permission to create and modify S3 buckets in the target account
- Credentials supplied the usual way: `aws configure`, `AWS_PROFILE`, or environment variables. Nothing in this project stores a key

## How to use it

```bash
# 1. Download the provider plugins
terraform init

# 2. See what would be created, without creating it
terraform plan

# 3. Create it
terraform apply
```

To change the defaults, copy the example variables file and edit it:

```bash
cp terraform.tfvars.example terraform.tfvars
terraform plan
```

`terraform.tfvars` is gitignored, because real values often carry account-specific details.

## Variables

| Variable | Default | Meaning |
| --- | --- | --- |
| `project_name` | `demo-reports` | First part of the bucket name and a tag |
| `environment` | `dev` | One of `dev`, `test`, `staging`, `prod` |
| `aws_region` | `eu-west-1` | Region the bucket is created in |
| `force_destroy` | `false` | Allow `terraform destroy` to delete a bucket that still holds objects |

## Outputs

| Output | Value |
| --- | --- |
| `bucket_name` | Name of the bucket |
| `bucket_arn` | ARN, for IAM policies |
| `bucket_region` | Region the bucket lives in |

## Cost

Creating the bucket is free. What costs money is what you put in it and what you do with it: storage per GB per month, requests, and data transfer out. Versioning also means every overwritten object keeps its old copies, so storage grows faster than the objects you think you have.

For a bucket like this, used for a few test objects and then destroyed, the bill is normally a few cents. Left running with real data and no lifecycle policy on the objects themselves, it keeps costing money quietly. Check the current S3 pricing for your region before you point anything real at it.

## Cleanup

```bash
terraform destroy
```

Two things to know before you run it:

- If the bucket still has objects in it, `destroy` fails. That is intentional, because `force_destroy = false` is the safe default. Either empty the bucket first, or set `force_destroy = true` for the destroy run and set it back afterwards.
- Versioning keeps old object versions. A bucket that looks empty can still hold versions, and those count towards the delete. `force_destroy = true` removes them.

If you applied this to a real account and want to be sure nothing is left behind, check the S3 console for the bucket name printed in the outputs after the destroy finishes.

## What I learned

- Modern AWS provider versions want bucket settings as separate resources (`aws_s3_bucket_versioning`, `aws_s3_bucket_public_access_block`, and so on) rather than inline arguments on `aws_s3_bucket`. Splitting them out is verbose, but each setting can then be changed on its own without touching the bucket.
- "Private" is not one setting. The public access block is four flags, and the ownership control is what makes ACLs stop mattering. I had assumed a bucket was private by default until I read what each of those resources actually does.
- Bucket names are globally unique, so a random suffix is simpler than trying to pick a name nobody else has taken.
- Validation blocks on variables are cheap and catch the mistake before `plan` produces something confusing. A typo in `environment` should fail loudly, not create a bucket called `demo-reports-prd-1a2b3c4d`.
- The risky default is `force_destroy = true`. Leaving it false means a destroy that would throw away data fails instead, which is the behaviour I want when I am tired.
- Every resource here is free-standing, so the whole project is one `terraform destroy` away from gone. That is the habit worth keeping: build it so it can be removed completely.
