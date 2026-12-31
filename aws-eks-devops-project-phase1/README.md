# AWS EKS DevOps Project — Phase 1

Region: `ap-south-1` (Mumbai)

This repository is built in phases. Phase 1 establishes the repository layout, Terraform toolchain, AWS identity check, secure S3 remote-state bucket, and Jenkins infrastructure pipeline skeleton. The VPC and EKS resources are intentionally added in later phases.

## Prerequisites

- An AWS account with permission to create S3 buckets and read caller identity.
- AWS CLI v2 and Terraform >= 1.10.
- Git.
- A dedicated Jenkins EC2 instance with an attached IAM instance profile. Do not store AWS access keys in GitHub or Jenkinsfiles.
- A globally unique S3 bucket name is generated from the AWS account ID and region.

## Repository layout

```text
terraform/
  bootstrap/                 # one-time local-state bootstrap for S3 state bucket
  environments/dev/          # main environment; uses S3 backend after bootstrap
  modules/vpc/               # Phase 2
  modules/eks/               # Phase 3
application/                 # application added in a later phase
kubernetes/                  # manifests added in later phases
argocd/                      # GitOps configuration added later
monitoring/                  # Prometheus/Grafana/Blackbox added later
jenkins/                     # Jenkins pipeline definitions
```

## Phase 1A — verify tools and AWS identity

```bash
terraform version
aws --version
git --version
aws sts get-caller-identity
aws configure get region
```

The identity command must return the expected AWS account and ARN. If running on EC2, prefer an IAM instance profile. For a local workstation, use an AWS IAM Identity Center profile or another approved credential mechanism.

Set the region for this shell:

```bash
export AWS_REGION=ap-south-1
export AWS_DEFAULT_REGION=ap-south-1
```

Windows PowerShell:

```powershell
$env:AWS_REGION = "ap-south-1"
$env:AWS_DEFAULT_REGION = "ap-south-1"
```

## Phase 1B — create the remote-state bucket

The bootstrap stack uses local state because the remote bucket does not exist yet. Run it once from a trusted admin workstation or the Jenkins EC2 instance using an appropriately scoped IAM role.

```bash
cd terraform/bootstrap
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan
terraform apply
```

Review the plan before applying. Copy the bucket name from the output:

```bash
terraform output -raw state_bucket_name
```

The bucket has versioning, server-side encryption, and public-access blocking enabled. Terraform's S3 backend uses native S3 lockfiles (`use_lockfile = true`), supported by Terraform 1.10+. See the official S3 backend documentation:
https://developer.hashicorp.com/terraform/language/backend/s3

**Do not delete this bucket.** It contains the Terraform state used to manage later infrastructure. Enable MFA/delete protections through your AWS account governance if available.

## Phase 1C — configure the dev backend

From `terraform/environments/dev`, create a local `backend.hcl` file using the example:

```bash
cp backend.hcl.example backend.hcl
```

Edit `backend.hcl` and replace `REPLACE_WITH_BOOTSTRAP_BUCKET_NAME` with the exact bucket output. Do not commit `backend.hcl`.

Then initialize:

```bash
terraform init -backend-config=backend.hcl
terraform fmt -check -recursive
terraform validate
terraform plan
```

The Phase 1 dev root currently only verifies AWS identity. No VPC or EKS resources are created in this phase.

## Phase 1D — GitHub

Create an empty GitHub repository named `aws-eks-devops-project`, then:

```bash
git init
git add .
git commit -m "Phase 1: add Terraform foundation and Jenkins pipeline"
git branch -M main
git remote add origin https://github.com/YOUR_GITHUB_USERNAME/aws-eks-devops-project.git
git push -u origin main
```

Replace `YOUR_GITHUB_USERNAME` with your GitHub username. If you clone the repository first, copy these files into the cloned directory instead of running `git init` again.

## Phase 1E — Jenkins

Install Git, AWS CLI v2, Terraform >= 1.10, and a compatible Java runtime on the Jenkins agent. Configure the Jenkins EC2 instance profile with the minimum permissions needed for the current stage:
- `sts:GetCallerIdentity`
- S3 bucket/object permissions for the Terraform state bucket, including lockfile object access
- For bootstrap only, permissions to create/configure the state bucket

Do not give the Jenkins role broad administrator access permanently. Add VPC/EKS permissions as narrowly scoped policies in later phases.

Create a Pipeline job:
- Pipeline definition: Pipeline script from SCM
- SCM: Git
- Repository URL: your GitHub repository
- Branch: `*/main`
- Script path: `jenkins/Jenkinsfile-infrastructure`

The pipeline expects `terraform/environments/dev/backend.hcl` to be created on the Jenkins agent. A later phase will add the VPC/EKS code and extend this pipeline with controlled apply approvals.

## Safety

- Never commit `terraform.tfstate`, `.terraform/`, `*.tfplan`, `backend.hcl`, AWS credentials, private keys, or secret values.
- Review `terraform plan` before every apply.
- Do not configure automatic `terraform destroy`.
- Use a separate state key per environment.
- Keep state bucket versioning enabled.
