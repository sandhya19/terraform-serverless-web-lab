# Terraform Serverless Web Platform on AWS (Modules, `.tfvars` & `terraform test`)

A hands-on Infrastructure as Code (IaC) lab demonstrating how DevOps engineers design, secure, and test reusable AWS infrastructure using **Terraform** and **Python**.

Rather than putting everything into a single `main.tf`, this repository models real-world multi-environment practices:
- **Reusable, Pre-Hardened Modules (`modules/serverless-web/`):** Provisions a private **S3** origin, **CloudFront** distribution with **Origin Access Control (OAC)**, **HTTP Security Headers** (HSTS, `X-Frame-Options`, `X-Content-Type-Options`), **API Gateway HTTP API**, and a **Python 3.12 Lambda** function.
- **Environment Separation (`.tfvars`):** Uses identical module logic across environments (`envs/dev/`) while parameterizing environment-specific settings via `.tfvars`.
- **Shift-Left Infrastructure Testing (`terraform test`):** Uses native `.tftest.hcl` plan-level assertions to verify HTTPS redirection, S3 public access blocks, and input validation rules *before* deploying any resources to AWS.

---

## Architecture Overview

```text
                       ┌──────────────────────────────────────┐
                       │        Amazon CloudFront (CDN)       │
                       │  • HTTPS Enforced (redirect-to-https)│
                       │  • Security Headers (HSTS, CSP, etc.)│
                       └──────────┬───────────────────────────┘
                                  │ Origin Access Control (OAC)
                                  ▼
                       ┌──────────────────────────────────────┐
                       │     Private Amazon S3 Bucket         │
                       │  • All Public Access Blocked         │
                       │  • Server-Side Encryption (AES256)   │
                       └──────────────────────────────────────┘

  Client Request ────► Amazon API Gateway (HTTP API) ────► Python 3.12 Lambda (/health)
```

---

## Repository Structure

```text
terraform-serverless-web-lab/
├── modules/
│   └── serverless-web/
│       ├── main.tf              # S3, OAC, CloudFront, Security Headers, Lambda, API Gateway
│       ├── variables.tf         # Parameterized module inputs + validation rules
│       └── outputs.tf           # Module outputs used by environments & tests
├── envs/
│   └── dev/
│       ├── main.tf              # Instantiates the serverless-web module
│       ├── variables.tf         # Root environment variables
│       ├── dev.tfvars           # Dev-specific configuration values
│       └── tests/
│           └── web.tftest.hcl   # Native Terraform plan-level assertions
└── src/
    └── handler.py               # Python Lambda handler with structured JSON logging
```

---

## Prerequisites

- **Terraform CLI** (`>= 1.9.0`)
- **AWS CLI** configured locally (required only for `terraform plan` / `apply`; `terraform test` runs plan-level assertions without provisioning resources)

---

## Quick Start (Run Locally Without Spending on AWS)

### 1. Clone the Repository
```bash
git clone https://github.com
cd terraform-serverless-web-lab/envs/dev
```

### 2. Initialize & Validate Syntax
```bash
terraform init
terraform fmt -check -recursive ../..
terraform validate
```

### 3. Run Native Terraform Tests (`terraform test`)
Execute the `.tftest.hcl` test suite to verify that CloudFront enforces HTTPS, S3 blocks public access, and invalid environment names are rejected:
```bash
terraform test
```
Expected output:
```text
tests/web.tftest.hcl... in progress
  run "verify_https_and_private_s3"... pass
  run "reject_invalid_environment"... pass
tests/web.tftest.hcl... tearing down
tests/web.tftest.hcl... pass

Success! 2 passed, 0 failed.
```

### 4. Preview Infrastructure Changes (`terraform plan`)
Inspect the exact 12 AWS resources Terraform would provision without creating them:
```bash
terraform plan -var-file=dev.tfvars
```

---

## Optional: Deploy & Tear Down Live Resources

If you want to deploy the live CloudFront distribution, API Gateway endpoint, and Lambda function to your AWS account:

```bash
terraform apply -var-file=dev.tfvars
```

Once tested, destroy all resources to avoid ongoing AWS charges:
```bash
terraform destroy -var-file=dev.tfvars
```

---

## Key Terraform Lessons Demonstrated

1. **Module Encapsulation:** Security controls (S3 Public Access Blocks, OAC, HTTPS redirection, HSTS headers) are baked into `modules/serverless-web/` so every environment inherits secure defaults automatically.
2. **Scoped `expect_failures` in `terraform test`:** In `.tftest.hcl` files, `expect_failures` must reference checkable objects in the root module being tested (such as root `var.environment`), rather than child module internals.
3. **Safe Previewing:** `terraform validate` checks HCL syntax offline, whereas `terraform plan` authenticates against AWS to compute the exact diff against live state before any changes are applied.

---

## Official Documentation & Learning Resources

- [HashiCorp Docs: Creating & Using Terraform Modules](https://hashicorp.com)
- [HashiCorp Docs: Write Terraform Tests (`terraform test`)](https://hashicorp.com)
- [HashiCorp Docs: S3 Remote State & Locking](https://hashicorp.com)
- [AWS Docs: Restricting Access to an Amazon S3 Origin with CloudFront OAC](https://amazon.com)