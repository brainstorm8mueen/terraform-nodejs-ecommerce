# 🛒 HeroX E-Commerce | Terraform + Docker + AWS

[![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC)](https://developer.hashicorp.com/terraform) [![Docker](https://img.shields.io/badge/Containers-Docker-2496ED)](https://www.docker.com/) [![AWS](https://img.shields.io/badge/Cloud-AWS-FF9900)](https://aws.amazon.com/) [![Node.js](https://img.shields.io/badge/API-Node.js-339933)](https://nodejs.org/) [![License: MIT](https://img.shields.io/badge/License-MIT-green)](LICENSE)

**HeroX DevOps Skill Test · 50 marks · 1-hour target**

Five independently Dockerized e-commerce components, deployed to one Ubuntu EC2 instance using Terraform. The frontend is public on port **80**; four backend APIs remain on a private Docker bridge network. MongoDB Atlas provides persistence and AWS Systems Manager Parameter Store protects connection strings.

> **Live demo (while the instance is running):** [http://35.168.58.247](http://35.168.58.247)
> **Submission:** [brainstorm8mueen/terraform-nodejs-ecommerce](https://github.com/brainstorm8mueen/terraform-nodejs-ecommerce)
> **Upstream source:** [AtharvaAI/E-CommerceStore](https://github.com/AtharvaAI/E-CommerceStore.git)

![Publicly accessible e-commerce homepage](screenshots/10-public-frontend.png)

---

> ### 🔐 Featured Project: HeroX v1.1 Security Hardening & AWS Validation
>
> **Beyond the original DevOps assignment**, I completed an independent
> security-improvement exercise focused on container hardening,
> application security and reproducible AWS infrastructure.
>
> **Security improvements**
> - Reduced reported severity-rated Docker Scout findings from **220 to 0**
>   across selected local image comparisons at scan time.
> - Introduced JWT authentication, ownership checks and service-token protection.
> - Hardened container images using non-root runtime configurations.
> - Isolated MongoDB Atlas test databases and AWS SSM credentials.
> - Validated deployment through Terraform and a clean Ubuntu EC2 replacement.
>
> **Verified evidence:** Five running containers, four MongoDB connections,
> API authentication checks and restricted-operation tests.
>
> ⚠️ **Release limitation:** v1.1 Option A intentionally disables checkout,
> payments, refunds and administrative mutations. It is not a
> production-ready replacement for v1.0.
>
> 📘 [[**Read the full Security Review**](security-improvements/v1.1/SECURITY_REVIEW.md)](security-improvements/v1.1/SECURITY_REVIEW.md)
>
> 🏗️ [[**Explore the isolated Terraform deployment**](security-improvements/v1.1/terraform/README.md)](security-improvements/v1.1/terraform/README.md)
>
> 📸 [[**View security testing screenshots**](screenshots/security-review/)](screenshots/security-review/)
>
> > 🔀 [**View Pull Request #1**](https://github.com/brainstorm8mueen/terraform-nodejs-ecommerce/pull/1)
>
> **Original v1.0 assignment:** Preserved separately below.

---

## Contents

- [Results at a glance](#results-at-a-glance)
- [Architecture](#architecture)
- [Repository structure](#repository-structure)
- [Prerequisites and source setup](#prerequisites-and-source-setup)
- [Local Docker build and validation](#local-docker-build-and-validation)
- [Docker Hub publishing](#docker-hub-publishing)
- [MongoDB Atlas and secret management](#mongodb-atlas-and-secret-management)
- [Terraform deployment](#terraform-deployment)
- [AWS verification](#aws-verification)
- [Challenges, fixes and lessons learned](#challenges-fixes-and-lessons-learned)
- [Evidence gallery](#evidence-gallery)
- [Security, limitations and cleanup](#security-limitations-and-cleanup)

## Results at a glance

| Assessment requirement | Implementation / verified result |
|---|---|
| Five services and Dockerfiles | React/Nginx frontend; Node.js user, product, cart and order APIs |
| Local images and containers | Five images built, five containers passed HTTP health checks |
| Docker Hub | Five images tagged `1.0` and published under `brainstorm8mueen` |
| Terraform infrastructure | **13 resources added, 0 changed, 0 destroyed** on initial apply |
| Public frontend | HTTP **200** at `http://35.168.58.247` |
| Backend API | Products and categories returned HTTP **200** through public Nginx proxy after remediation |
| Deployment evidence | Screenshots in [`screenshots/`](screenshots/) |

> **Scope:** This is a demonstrable microservices deployment, not a production-grade commerce/payment platform. Product and category queries returned empty collections in the recorded tests. Full checkout and payment flows were not independently verified.

## Architecture

```text
Internet / Browser
       |
       | HTTP :80
       v
AWS EC2 t3.small (Ubuntu 22.04, 12 GiB encrypted gp3)
  VPC 10.20.0.0/16 | public subnet 10.20.1.0/24
  Security group: inbound TCP 80 only
       |
       v
  Nginx + React frontend (:3000 inside container)
       |
       +-- /api/auth, /api/users ------> user-service (:3001)
       +-- /api/products, /categories -> product-service (:3002)
       +-- /api/cart ------------------> cart-service (:3003)
       +-- /api/orders, /payments -----> order-service (:3004)
                                            |
                                MongoDB Atlas Cluster0 (TLS)

EC2 IAM instance profile --> SSM Parameter Store SecureString
AWS Systems Manager Session Manager --> keyless EC2 shell
```

All five containers join `herox-network`. Backend container ports are **not published** to the EC2 host; Nginx forwards same-origin `/api/*` requests. Terraform creates the VPC, public subnet, internet gateway, route table/association, security group, EC2 instance, IAM role, instance profile and policies. No NAT gateway, load balancer or SSH key pair is required.

| Service | Docker Hub image | Container port | Purpose |
|---|---|---:|---|
| Frontend | `brainstorm8mueen/herox-frontend:1.0` | 3000 | React UI served by Nginx |
| User | `brainstorm8mueen/herox-user:1.0` | 3001 | User/auth APIs |
| Products | `brainstorm8mueen/herox-products:1.0` | 3002 | Products/categories APIs |
| Cart | `brainstorm8mueen/herox-cart:1.0` | 3003 | Shopping cart APIs |
| Orders | `brainstorm8mueen/herox-orders:1.0` | 3004 | Orders/payment routes |

## Repository structure

```text
.
├── backend/
│   ├── user-service/       # server.js, routes, models, package*.json, Dockerfile, .dockerignore
│   ├── product-service/    # server.js, routes, models, package*.json, Dockerfile, .dockerignore
│   ├── cart-service/       # server.js, routes, models, package*.json, Dockerfile, .dockerignore
│   └── order-service/      # server.js, routes, models, package*.json, Dockerfile, .dockerignore
├── frontend/               # React source, nginx.conf, multi-stage Dockerfile
├── terraform/
│   ├── provider.tf         # provider, region, profile, account guard
│   ├── network.tf          # VPC, subnet, gateway, routes
│   ├── security.tf         # inbound 80, outbound access
│   ├── iam.tf              # EC2 SSM and scoped parameter access
│   ├── ec2.tf              # Ubuntu EC2, IMDSv2, encrypted disk, user-data
│   ├── outputs.tf          # instance ID, IP, DNS and URL
│   ├── user-data.sh.tftpl  # Docker installation, secret retrieval, container launch
│   └── .terraform.lock.hcl # pinned provider selection
├── screenshots/            # assessment evidence
├── .gitignore
├── LICENSE
└── README.md
```

Generated `frontend/build`, `node_modules`, `.terraform`, `tfplan`, `*.tfstate`, `.env` and private credentials must **not** be committed.

## Prerequisites and source setup

- Git, Node.js/npm, Docker Desktop or Engine, Terraform CLI and AWS CLI.
- AWS credentials with EC2/VPC/IAM/SSM permissions. The demonstrated profile is `herox-lab`, account `960346386867`, region `us-east-1`. **Use your own profile and update the provider's account guard when reproducing.**
- Docker Hub account with five public repositories.
- MongoDB Atlas cluster, a dedicated database user and a restricted IP access list.

The supplied source was cloned separately, **not nested inside the submission repository**:

```powershell
cd D:\Per\Learn\HV\HeroX-Submission
git clone https://github.com/AtharvaAI/E-CommerceStore.git E-CommerceStore-source
```

A new GitHub submission repository was created and cloned independently. Its source `backend/` and `frontend/` directories were copied from the upstream project, excluding `.git`, `node_modules` and `.env` files. The original MIT [`LICENSE`](LICENSE) was preserved. **A GitHub fork is not necessary for this submission**, although the source is credited here.

Changes made for the assessment include Dockerfiles for all five components, production `node server.js` startup, package lockfiles, non-root backend execution, HTTP health checks, a production Nginx frontend and same-origin API routing, Terraform infrastructure and automated EC2 deployment. A React Hook dependency warning in `CartContext.js` was corrected and the frontend built successfully.

## Local Docker build and validation

From the submission repository root:

```powershell
docker build -t herox-user:1.0 ./backend/user-service
docker build -t herox-products:1.0 ./backend/product-service
docker build -t herox-cart:1.0 ./backend/cart-service
docker build -t herox-orders:1.0 ./backend/order-service
docker build -t herox-frontend:1.0 ./frontend
docker image ls
```

Backend Dockerfiles use `node:22-alpine`, `npm ci --omit=dev`, `USER node` and an HTTP `/health` check. The frontend uses a multi-stage Node build and Nginx runtime. All five containers were verified healthy locally.

```powershell
docker network create herox-network
```

Provide **four private, database-specific** `MONGODB_URI` environment files outside the repository. Then start each backend with its matching `--env-file`, `--network herox-network` and `--restart unless-stopped`, without `-p` host publishing. Example (replace path with your own protected local file):

```powershell
docker run -d --name product-service --network herox-network `
  --env-file 'D:\private\product-service.env' --restart unless-stopped herox-products:1.0
```

Repeat for `user-service`, `cart-service` and `order-service` with their corresponding images and env files. Then start the frontend:

```powershell
docker run -d --name herox-frontend --network herox-network `
  -p 127.0.0.1:8080:3000 --restart unless-stopped herox-frontend:1.0

docker ps --format 'table {{.Names}}	{{.Status}}	{{.Ports}}'
curl.exe -i http://localhost:8080/api/products
curl.exe -i http://localhost:8080/api/categories
```

Local validation returned HTTP 200 for the homepage, products and categories; the latter two had empty datasets. See [local container evidence](screenshots/02-five-running-containers_local.png) and [API evidence](screenshots/04-backend-api-validation.png).

## Docker Hub publishing

```powershell
docker login
docker tag herox-user:1.0 brainstorm8mueen/herox-user:1.0
docker tag herox-products:1.0 brainstorm8mueen/herox-products:1.0
docker tag herox-cart:1.0 brainstorm8mueen/herox-cart:1.0
docker tag herox-orders:1.0 brainstorm8mueen/herox-orders:1.0
docker tag herox-frontend:1.0 brainstorm8mueen/herox-frontend:1.0

docker push brainstorm8mueen/herox-user:1.0
docker push brainstorm8mueen/herox-products:1.0
docker push brainstorm8mueen/herox-cart:1.0
docker push brainstorm8mueen/herox-orders:1.0
docker push brainstorm8mueen/herox-frontend:1.0
```

Verify the repositories are **Public** and the `1.0` tags exist before EC2 deployment. The Products image was initially absent from the registry and was pushed again successfully. See [published image evidence](screenshots/05-dockerhub-published-images.png).

## MongoDB Atlas and secret management

The original application uses four databases on **Cluster0**:

| Database | Service | Atlas role |
|---|---|---|
| `ecommerce_users` | User | `readWrite` |
| `ecommerce_products` | Products | `readWrite` |
| `ecommerce_carts` | Cart | `readWrite` |
| `ecommerce_orders` | Orders | `readWrite` |

A dedicated Atlas database user `herox_app` was assigned database-scoped permissions. The collection field was left **blank** to cover all collections in each database. Atlas allows only approved client IPs: local development used a `/32` entry; EC2 egress used `35.168.58.247/32` during the demonstrated run. Update the IP access list if the EC2 public address changes. Do **not** use `0.0.0.0/0`.

Secrets were stored separately from Terraform using **AWS SSM Parameter Store SecureString**:

```text
/herox/ecommerce/user
/herox/ecommerce/products
/herox/ecommerce/cart
/herox/ecommerce/orders
```

Each parameter contains a complete database-specific URI. Create these securely **before** applying Terraform; never put them in source files, `.tfvars`, plans, screenshots or Git history. The EC2 IAM role can read only `/herox/ecommerce/*`; the instance retrieves them during first boot. This means Terraform alone reproduces the infrastructure, while Atlas provisioning and SecureString values are documented **external prerequisites**.

For verification without exposing values:

```powershell
aws ssm describe-parameters --region us-east-1 --profile herox-lab `
  --parameter-filters 'Key=Name,Option=BeginsWith,Values=/herox/ecommerce/' `
  --query 'Parameters[].{Name:Name,Type:Type}' --output table
```

## Terraform deployment

Terraform provider: AWS `~> 6.0` (the recorded run initialized v6.75.0). The provider is configured with `profile = "herox-lab"`, `region = "us-east-1"` and `allowed_account_ids = ["960346386867"]` to avoid deploying into the wrong account. Edit these values for another environment.

**Actual demonstrated infrastructure:**

| Resource | Value |
|---|---|
| VPC | `herox-vpc`, `10.20.0.0/16` |
| Public subnet | `herox-public-subnet`, `10.20.1.0/24`, `us-east-1a` |
| Internet gateway | `herox-internet-gateway` |
| Route table | `herox-public-route-table`, default route via IGW |
| Security group | `herox-ecommerce-sg`, public inbound TCP 80 only |
| EC2 | `herox-ecommerce-ec2`, `i-07a0f0633d700cb2f` |
| AMI | Ubuntu 22.04 LTS, selected via Canonical AMI lookup |
| Instance / disk | `t3.small`, 12 GiB encrypted gp3 |
| IAM | EC2 role + instance profile, SSM Session Manager and scoped SecureString read |
| Public IP / DNS | `35.168.58.247` / `ec2-35-168-58-247.compute-1.amazonaws.com` |

Run from `terraform/`:

```powershell
aws sts get-caller-identity --profile herox-lab
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output
```

The initial apply completed with **13 added, 0 changed, 0 destroyed**. Outputs: `instance_id`, `public_ip`, `public_dns`, `application_url`.

EC2 user-data installs Docker and AWS CLI, creates the bridge network, fetches SSM parameters with retries, pulls the five public images and launches the backends before the frontend. Backend host ports remain unpublished; frontend host port 80 maps to container port 3000. The script uses Unix LF endings and logs to `/var/log/herox-deployment.log`.

![Terraform deployment completed](screenshots/07-terraform-apply.png)

## AWS verification

No SSH key pair was assigned. EC2 was accessed through **AWS Systems Manager Session Manager**, using the instance IAM role. To check SSM registration from your laptop:

```powershell
aws ssm describe-instance-information --region us-east-1 --profile herox-lab `
  --query 'InstanceInformationList[].{InstanceId:InstanceId,PingStatus:PingStatus}' --output table
```

In AWS Console: **EC2 → Instances → herox-ecommerce-ec2 → Connect → Session Manager**. Inside the Ubuntu shell:

```bash
sudo docker ps --format 'table {{.Names}}	{{.Image}}	{{.Status}}	{{.Ports}}'
sudo docker inspect --format '{{.Name}} | Restarts={{.RestartCount}} | Health={{.State.Health.Status}}' user-service product-service cart-service order-service herox-frontend
sudo docker exec herox-frontend nginx -t
```

Recorded EC2 evidence shows five healthy containers. The backend containers experienced early restarts during Atlas network troubleshooting; restart counts subsequently stopped increasing. The frontend remained healthy.

From a laptop or external browser:

```powershell
curl.exe -i --max-time 15 http://35.168.58.247
curl.exe -s -o NUL -w 'Products HTTP %{http_code}' http://35.168.58.247/api/products
curl.exe -s -o NUL -w 'Categories HTTP %{http_code}' http://35.168.58.247/api/categories
```

The recorded final tests returned **HTTP 200** for the public homepage, Products API and Categories API. See [AWS API screenshot](screenshots/09-aws-backend-api-validation.png). HTTP is permitted for the skill test; a real deployment should add HTTPS, a stable domain and certificate.

## Challenges, fixes and lessons learned

| Challenge | Diagnosis and correction | Lesson |
|---|---|---|
| Atlas connection failed locally | Windows Node.js resolved SRV via `127.0.0.1` and returned `ECONNREFUSED`; process-local DNS `1.1.1.1` worked | Test SRV DNS from the actual runtime, not just OS tools |
| MongoDB authorization denied `find` | Atlas role collection scope was corrected by leaving collection blank; product/category queries then returned 200 | Verify effective privileges, not merely role labels |
| Docker Hub token TLS timeout | Base image pull initially timed out; retry after checking HTTPS connectivity succeeded | Separate registry connectivity from Dockerfile failures |
| Container name conflicts | Old stopped containers from another project occupied service names; only the conflicting containers were removed | Inspect before cleanup; avoid global prune |
| Missing Products image on Hub | Registry manifest inspection found one missing image; it was pushed and verified | Verify every published image before deployment |
| Windows CRLF in Linux user-data | Converted `user-data.sh.tftpl` to LF, preserving shebang | Validate cross-platform scripts before first boot |
| First EC2 backend restarts | Atlas TLS errors while EC2 public egress IP was not yet allowlisted; added `/32` IP | Network allowlisting is a separate prerequisite from IAM |
| Public API returned 502 | Nginx logged refused connections to an earlier backend IP; direct backend call worked, and Nginx reload restored routing | Distinguish app availability from reverse-proxy upstream state |
| No EC2 key pair | Session Manager was Online through instance profile | Keyless administration avoids opening SSH |

**Engineering takeaway:** Healthy containers are necessary but not sufficient. Validate browser → Nginx → service → database separately; capture logs, DNS, TCP, effective permissions and API status to isolate faults. The assessment also exposed a future hardening opportunity: dynamic Docker DNS resolution in Nginx would avoid relying on a manual reload after backend IP changes. That improvement is **not claimed as implemented** in this version.

## Evidence gallery

All evidence is stored in [`screenshots/`](screenshots/). Filenames match the actual captured artifacts.

| Screenshot | What it demonstrates |
|---|---|
| [01 Docker images](screenshots/01-docker-images.png) | Five locally built images |
| [02 Docker Desktop containers](screenshots/02-five-running-containers.png) | Five running local containers |
| [02 Local health checks](screenshots/02-five-running-containers_local.png) | Five healthy local containers |
| [03 Local frontend](screenshots/03-local-frontend.png) | Homepage on localhost:8080 |
| [04 Local backend APIs](screenshots/04-backend-api-validation.png) | Products/categories HTTP 200 |
| [05 Docker Hub](screenshots/05-dockerhub-published-images.png) | Five published images |
| [06 Terraform plan](screenshots/06-terraform-plan.png) | 13 resources planned |
| [07 Terraform apply](screenshots/07-terraform-apply.png) | 13 resources created and outputs |
| [08a AWS network](screenshots/08a-aws-network.png) | VPC, subnet, route table, IGW |
| [08b AWS EC2](screenshots/08b-aws-ec2.png) | Running EC2, IP, instance type, IAM role |
| [08c AWS security group](screenshots/08c-aws-security-group.png) | Public inbound TCP 80 |
| [09 EC2 containers](screenshots/09-ec2-containers.png) | Five healthy containers on EC2 |
| [09 AWS backend APIs](screenshots/09-aws-backend-api-validation.png) | Public Products/Categories HTTP 200 |
| [10 Public frontend](screenshots/10-public-frontend.png) | Browser access via public EC2 IP |

### Infrastructure evidence

![AWS VPC resource map](screenshots/08a-aws-network.png)

![EC2 instance details](screenshots/08b-aws-ec2.png)

![EC2 security group rules](screenshots/08c-aws-security-group.png)

### Container and API evidence

![Five healthy Docker containers on AWS EC2](screenshots/09-ec2-containers.png)

![Public backend API validation](screenshots/09-aws-backend-api-validation.png)

## HeroX v1.1: Security Hardening and Independent AWS Validation

**Separate optional security demonstration.** The original v1.0 assignment and its Terraform state are preserved. v1.1 Option A is **not** a functional replacement: checkout, cancellation, payment/refund and administrative mutations are intentionally restricted.

- **Motivation:** Docker Scout reported 220 severity-rated findings across the five original local v1.0 images (9 critical, 140 high, 66 medium, 5 low), plus 15 unknown-severity frontend findings. Selected local hardened candidates reported 0 known CVEs at scan time. These are per-image findings, not deduplicated unique CVEs; published registry builds must be assessed separately.
- **Controls:** non-root runtime images, updated dependencies, JWT checks for Cart/Orders, ownership boundaries, service-token protection for inventory and conditional stock updates. The restricted Option A paths returned the expected 401/403 responses in tests.
- **Supply chain:** five `brainstorm8mueen/herox-*:1.1` tags were published with Buildx SBOM/provenance attestations. The published User image passed the Scout attestation policy but remained **5/7 policies, B (78%)** due to copyleft licences and an unapproved Alpine 3.25 base-image policy. Do not interpret 0 reported CVEs as complete compliance.
- **Independent deployment:** a separate Terraform root created 13 AWS resources (0 changed, 0 destroyed). After an Nginx upstream DNS failure caused by `products-service`/`orders-service` naming, the bootstrap was corrected to `product-service`/`order-service`. Terraform then replaced **one v1.1 EC2 instance** (1 added, 1 destroyed), leaving the other resources unchanged. The replacement started all five containers without manual alias repairs.
- **Database isolation:** separate MongoDB Atlas `_vfix` databases and the dedicated `herox_app_vfix` user, with six v1.1 AWS SSM SecureString parameters. Four database pings and expected database-name checks passed on the replacement EC2.
- **Observed HTTP tests:** public `/`, `/api/products`, `/api/categories` returned 200; unauthenticated `/api/auth/me` returned 401. Five Orders restricted operations returned 403, and Products create/update/delete returned 403 while stock without token returned 401. These are selected tests, not a full penetration test or end-to-end commerce validation.

### Security evidence

![Local Docker Scout comparison](screenshots/security-review/docker-scout-before-after.png)

![Terraform v1.1 EC2 replacement](screenshots/security-review/04-terraform-v11-replacement.png)

![Clean Ubuntu container startup](screenshots/security-review/05-ubuntu-v11-clean-start.png)

![Public API verification](screenshots/security-review/08-v11-public-api-validation.png)

See [the detailed v1.1 security review](security-improvements/v1.1/SECURITY_REVIEW.md) and [isolated Terraform instructions](security-improvements/v1.1/terraform/README.md). Evidence reflects the short-lived test deployment; public IPs may change or stop responding after cleanup.

## Security, limitations and cleanup

- Only TCP **80** is publicly allowed inbound. No SSH or backend ports are exposed via the EC2 security group.
- EC2 uses IMDSv2, encrypted EBS, an IAM instance role, SSM Session Manager and scoped SSM parameter access.
- MongoDB Atlas uses TLS, a dedicated least-privilege database user and an IP allowlist. Atlas and SSM secrets are provisioned outside Terraform, so a fresh environment needs those prerequisites before `apply`.
- Docker runtime environment files on EC2 contain decrypted credentials and are root-readable; restrict access and rotate/revoke credentials when finished. Never upload these files or Terraform state.
- The frontend is **HTTP only**, with no TLS certificate or custom DNS. Its public IP can change if the instance is replaced.
- Initial Node/React dependencies included deprecated packages and npm audit findings. A dependency upgrade and full vulnerability remediation were **not verified** as part of this exercise.
- Nginx currently uses static upstream resolution; after backend recreation, an Nginx reload may be necessary. This is a documented limitation rather than a claimed permanent fix.
- The application is a demonstration; do not enter real customer or payment information.

**After the evaluator no longer needs the live endpoint:**

```powershell
cd D:\Per\Learn\HV\HeroX-Submission	erraform-nodejs-ecommerce	erraform
terraform plan -destroy
terraform destroy
```

Confirm the EC2 instance and associated Terraform resources are removed. The four SSM SecureString parameters were created **outside Terraform** and must be deleted separately when no longer needed; review and remove the Atlas EC2 IP allowlist entry as well. Keep the repository, screenshots and documentation for assessment. **Do not destroy the instance before live evaluation if the assessor needs the public URL.**

---

## Credits

Starter application source: **AtharvaAI**, [E-CommerceStore](https://github.com/AtharvaAI/E-CommerceStore.git). Original MIT copyright and licence notice are preserved in [`LICENSE`](LICENSE). Terraform infrastructure, Docker packaging, deployment automation, integration and verification were added for the HeroX DevOps skill test.
