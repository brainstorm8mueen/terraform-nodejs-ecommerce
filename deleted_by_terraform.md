# HeroX AWS Cleanup Evidence

> **Status: Pending execution.** This document records the controlled cleanup procedure and should only be marked complete after commands succeed. The initial deployment, source files, README and existing assessment screenshots remain unchanged.

## Scope

- AWS account: `960346386867`
- AWS CLI profile: `herox-lab`
- Region: `us-east-1`
- Terraform directory: `terraform/`
- Deployed EC2: `i-07a0f0633d700cb2f` (`herox-ecommerce-ec2`)
- Initial apply: **13 resources added**
- Public endpoint during demonstration: `http://35.168.58.247`

## Before destroying

1. Confirm that the evaluator **does not require the live endpoint**. Destroying the instance makes the URL unavailable.
2. Preserve screenshots of the successful frontend, APIs, EC2, Terraform plan/apply and Docker containers.
3. Keep `terraform.tfstate` locally and backed up securely. Never commit state, saved plans or secret files.
4. Use VS Code PowerShell in the same working copy and AWS account used for deployment.

```powershell
Set-Location 'D:\Per\Learn\HV\HeroX-Submission\terraform-nodejs-ecommerce\terraform'
aws sts get-caller-identity --profile herox-lab
terraform state list
terraform plan -destroy -out=destroy.tfplan
terraform show -no-color destroy.tfplan
```

Review the destroy plan carefully. It should target only the HeroX-managed resources, including EC2, VPC/subnet, routing, security group and IAM resources. **Do not proceed if unexpected resources are listed.**

## Destroy Terraform-managed resources

```powershell
terraform apply destroy.tfplan
```

Expected on successful cleanup: `Apply complete! Resources: 0 added, 0 changed, 13 destroyed.` The exact count must come from the real output; partial failures require investigation before retrying.

**Screenshot reminder:** Save `screenshots/11-terraform-destroy.png` showing the successful apply summary, without credentials or sensitive details.

## Verify cleanup

```powershell
terraform state list
aws ec2 describe-instances --instance-ids i-07a0f0633d700cb2f --region us-east-1 --profile herox-lab --query 'Reservations[].Instances[].{ID:InstanceId,State:State.Name}' --output table
```

An empty Terraform state is expected. EC2 may show `terminated` temporarily, or the instance lookup may eventually return `InvalidInstanceID.NotFound`. Also inspect the AWS console for remaining tagged `HeroX-Ecommerce` resources and unexpected chargeable assets.

## Manually provisioned resources (not destroyed by Terraform)

The four MongoDB URI values were created in SSM Parameter Store **outside Terraform**, so `terraform destroy` does **not** remove them. Once no longer needed, remove them deliberately:

```powershell
aws ssm describe-parameters --region us-east-1 --profile herox-lab --parameter-filters 'Key=Name,Option=BeginsWith,Values=/herox/ecommerce/' --query 'Parameters[].{Name:Name,Type:Type}' --output table
```

After confirming the names are exclusively for this lab:

```powershell
aws ssm delete-parameter --name /herox/ecommerce/user --region us-east-1 --profile herox-lab
aws ssm delete-parameter --name /herox/ecommerce/products --region us-east-1 --profile herox-lab
aws ssm delete-parameter --name /herox/ecommerce/cart --region us-east-1 --profile herox-lab
aws ssm delete-parameter --name /herox/ecommerce/orders --region us-east-1 --profile herox-lab
```

In MongoDB Atlas, remove the temporary `35.168.58.247/32` IP access-list entry, and revoke or rotate the `herox_app` database credentials if dedicated to the lab. Delete local plaintext `.env` files in `D:\Per\Learn\HV\HeroX-Evidence\private` after verifying they are no longer needed. **Do not delete unrelated Atlas resources.**

## Evidence to add after successful cleanup

- [ ] `screenshots/11-terraform-destroy.png` captured and reviewed
- [ ] Terraform state contains no managed resources
- [ ] EC2 terminated / no unexpected HeroX resources remain
- [ ] Four SSM parameters removed
- [ ] Temporary Atlas EC2 IP entry removed
- [ ] Commit this document and screenshot in a separate Git commit, preserving the original submission commit `037f854`

> Note: This is an optional operational-lifecycle supplement, not evidence that cleanup has already happened. Do not modify or replace the original deployment screenshots.
