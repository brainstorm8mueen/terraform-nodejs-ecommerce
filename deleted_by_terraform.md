# HeroX AWS Cleanup Evidence | v1.0

> **Status: Completed and verified on 20 December 2026.**
>
> The original HeroX v1.0 Terraform-managed infrastructure was
> successfully destroyed after deployment and testing evidence
> had been preserved.
>
> The original application source, Docker Hub images, Git history
> and assessment screenshots remain available.

## 1. Scope

| Item | Details |
|---|---|
| AWS account | `960346386867` |
| AWS profile | `herox-lab` |
| Region | `us-east-1` |
| Terraform directory | `terraform/` |
| EC2 instance | `i-07a0f0633d700cb2f` |
| Original public IP | `35.168.58.247` |
| Initial deployment | 13 resources created |
| Cleanup method | Terraform saved destroy plan |

The original deployment used Ubuntu EC2, Docker, AWS IAM,
VPC networking and MongoDB Atlas.

## 2. Verified Cleanup Results

| Verification | Result |
|---|---|
| Terraform resources destroyed | **13** |
| Resources added | 0 |
| Resources changed | 0 |
| Terraform state | No managed resources listed |
| Original EC2 | Terminated |
| Four v1.0 SSM parameters | Deleted |
| Invalid SSM parameter deletions | 0 |
| Atlas EC2 IP entry | Removed, as confirmed |
| Original Git source | Preserved |
| Docker Hub v1.0 images | Preserved |

### Terraform Destroy Evidence

The screenshot shows the successful Terraform destruction,
empty managed-resource listing and terminated EC2 instance.

![HeroX v1.0 Terraform Destroy](screenshots/11-terraform-destroy.png)

**Note:** These checks verify the scoped Terraform and SSM cleanup.
A separate AWS inventory and billing review is required to
rule out unexpected remaining chargeable resources.

## 3. Cleanup Procedure Used

The following commands document the controlled cleanup process.

### 3.1 Verify AWS identity and Terraform state

```powershell
Set-Location "D:\Per\Learn\HV\HeroX-Submission\terraform-nodejs-ecommerce\terraform"

aws sts get-caller-identity --profile herox-lab

terraform state list
```

### 3.2 Generate and review destroy plan

```powershell
terraform plan -destroy -out "destroy-v10.tfplan"
```

The plan was reviewed before execution.

Verified plan:

```text
Plan: 0 to add, 0 to change, 13 to destroy.
```

### 3.3 Execute reviewed destroy plan

```powershell
terraform apply "destroy-v10.tfplan"
```

Actual result:

```text
Apply complete! Resources: 0 added, 0 changed, 13 destroyed.
```

### 3.4 Verify infrastructure removal

```powershell
terraform state list
```

No managed resources were returned.

EC2 verification:

```powershell
aws ec2 describe-instances `
  --instance-ids i-07a0f0633d700cb2f `
  --region us-east-1 `
  --profile herox-lab `
  --query "Reservations[].Instances[].{ID:InstanceId,State:State.Name}" `
  --output table
```

AWS reported:

```text
i-07a0f0633d700cb2f  terminated
```

## 4. SSM Parameter Store Cleanup

Four original HeroX parameters were removed:

- `/herox/ecommerce/user`
- `/herox/ecommerce/products`
- `/herox/ecommerce/cart`
- `/herox/ecommerce/orders`

The deletion was performed after confirming the exact
parameter names.

The AWS response reported successful deletion with no
invalid parameters.

A subsequent `/herox/` parameter inventory returned no entries,
following cleanup of both v1.0 and v1.1.

No secret values were included in the Git repository.

## 5. MongoDB Atlas Cleanup

The temporary v1.0 EC2 network-access entry was removed,
as confirmed during the cleanup process.

The shared MongoDB Atlas cluster was not part of the
Terraform destroy operation.

Original application databases and unrelated Atlas resources
must not be treated as deleted without separate verification.

## 6. Evidence Checklist

- [x] Original deployment evidence preserved
- [x] Terraform destroy plan reviewed
- [x] 13 Terraform-managed resources destroyed
- [x] Terraform state verified empty
- [x] Original EC2 verified terminated
- [x] Four v1.0 SSM parameters deleted
- [x] Temporary Atlas EC2 IP entry removed, as confirmed
- [x] Terraform destroy screenshot captured
- [x] Original Git source preserved
- [ ] Final AWS residual-resource and billing review

## 7. Related HeroX v1.1 Security Work

After completing the original assignment, a separate
security-hardening exercise was performed using Docker,
Docker Scout, Terraform, AWS SSM and isolated MongoDB databases.

The v1.1 implementation remains separate from the functional
v1.0 assignment.

For technical findings, test results and remaining limitations:

[[HeroX v1.md](security-improvements/v1.1/SECURITY_REVIEW.md)

[security-improvements/v1.1/terraform/README.md](security-improvements/v1.1/terraform/README.md)

[screenshots/security-review/09-terraform-v11-destroy.png](screenshots/security-review/09-terraform-v11-destroy.png)

---

**Final status:** The original HeroX v1.0 Terraform infrastructure
and associated SSM parameters were removed successfully.
Source code, Docker Hub images and assessment evidence remain preserved.
