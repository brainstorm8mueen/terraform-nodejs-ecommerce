# Isolated HeroX v1.1 Terraform test environment

This is a separate Terraform root. Do not copy the original `terraform.tfstate` here.

- Account: 960346386867, region: us-east-1, profile: herox-lab.
- Creates a dedicated VPC (10.30.0.0/16), public subnet, security group, IAM role, Ubuntu 22.04 EC2 t3.small and encrypted gp3 volume.
- Requires six existing SecureString parameters under `/herox/v11/` and a MongoDB Atlas network access entry for the **new** instance public IP.
- Only frontend TCP 80 is exposed. SSM Session Manager is preferred for diagnostics.
- v1.1 Option A intentionally disables checkout, cancellation, payments and administrative mutations.

## Safe preflight (from repository root)

```powershell
terraform -chdir=security-improvements/v1.1/terraform fmt -check
terraform -chdir=security-improvements/v1.1/terraform init
terraform -chdir=security-improvements/v1.1/terraform validate
terraform -chdir=security-improvements/v1.1/terraform plan -out=tfplan
terraform -chdir=security-improvements/v1.1/terraform show tfplan
```

Review the plan and confirm it only creates v1.1 resources before applying. **Do not apply automatically.** State and plan files must remain ignored by Git. `init` writes local provider metadata, and `plan` refreshes AWS data; neither should change infrastructure.

After explicit plan approval, `terraform -chdir=security-improvements/v1.1/terraform apply tfplan` creates billable AWS resources. The public IP will be assigned only then. Add **that IP/32** to Atlas network access (not `0.0.0.0/0`), then verify containers and API endpoints. The bootstrap may initially fail to connect until Atlas permits the IP.

## Security and cleanup

Do not put secrets in Terraform variables or state. The EC2 role reads only `/herox/v11/*`. The default AWS-managed SSM key is assumed; a customer-managed KMS key would require additional decrypt permissions. `user-data` writes temporary root-only env files under `/etc/herox-v11/`. Treat EC2 root and instance logs as sensitive. Public HTTP is for short-lived testing only, not production.

Do not run destroy until screenshots, logs, registry digests and deployment evidence are preserved. Destroy this Terraform root independently from the original `terraform/` root, then verify residual resources and billing. SSM parameters and Atlas users/network entries are external to this Terraform state and require separate review/cleanup.

## Verified deployment and recovery

The isolated Terraform configuration was formatted, initialized and validated using AWS provider 6.75.0. The initial plan created **13 resources** without changing or destroying original v1.0 resources. A first deployment revealed that `name="$svc-service"` generated `products-service` and `orders-service`, whereas Nginx expected `product-service` and `order-service`. After manual diagnosis, the bootstrap was permanently corrected to use explicit names. Terraform planned and performed **one v1.1 EC2 replacement** (1 added, 0 changed, 1 destroyed); it did **not** destroy and recreate the entire VPC/IAM stack.

On the replacement instance, all five containers started without manual Docker network changes; the frontend returned Nginx HTTP 200. Four MongoDB `_vfix` database pings passed, and selected public API/security checks returned expected responses. The test public IP was `100.62.88.9`; this is ephemeral, not a permanent endpoint. The original v1.0 Terraform state and EC2 were not targeted by the v1.1 plan.

### Windows PowerShell commands

Because the relative `-chdir=security-improvements/v1.1/terraform` form failed in the observed environment, enter the isolated directory first:

```powershell
Set-Location "D:\Per\Learn\HV\HeroX-Submission\terraform-nodejs-ecommerce\security-improvements\v1.1\terraform"
terraform fmt -check
terraform init
terraform validate
terraform plan -out=tfplan
terraform show -json tfplan
```

Review actions before any `terraform apply`. The current state is **not empty** while the test EC2 exists. Do not reapply an old saved plan or run `terraform destroy` without an independently reviewed destroy plan. Back up state securely outside Git. After cleanup, remove only the v1.1 Atlas IP allowlist entry and six `/herox/v11/` SSM parameters when no longer needed; preserve v1.0 resources until their own separately approved cleanup.

See [the security evidence](../../../screenshots/security-review/05-ubuntu-v11-clean-start.png) and [the full review](../SECURITY_REVIEW.md).

## Final Infrastructure Cleanup

**Status: Completed and verified on 20 December 2026.**

The isolated HeroX v1.1 environment was destroyed after
successful deployment and security testing.

| Verification | Result |
|---|---|
| Terraform resources destroyed | 13 |
| Resources added | 0 |
| Resources changed | 0 |
| Terraform state | No managed resources remaining |
| Replacement EC2 | Terminated |
| Six v1.1 SSM parameters | Deleted |
| Temporary Atlas EC2 IP entries | Removed, as confirmed |

### Cleanup Evidence

[View v1.1 Terraform destroy screenshot](../../../screenshots/security-review/09-terraform-v11-destroy.png)

The original v1.0 environment was destroyed separately.

[View v1.0 cleanup documentation](../../../deleted_by_terraform.md)

**Note:** Historical deployment commands remain for reproducibility.
The AWS resources and SSM parameters must be recreated before
another deployment.

A final AWS billing review remains a separate verification.
