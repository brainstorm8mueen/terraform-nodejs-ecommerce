# HeroX E-commerce: Security Improvement Review (v1.1 Option A)

**Author:** Mueen Aziz Bhombal, Senior IT Engineer
**Review date:** 20 December 2026
**Status:** Security-focused demonstration validated on selected paths; **not production-ready and not a functional replacement for v1.0**

## 1. Why I undertook this work

The original objective was a DevOps practical assignment: containerise and deploy a multi-service Node.js e-commerce application using Docker and Terraform. During image inspection, I encountered vulnerability findings. As a Senior IT Engineer, I did not feel comfortable treating a successful build or deployment as the end of the exercise while known findings remained visible. That prompted a separate, voluntary security-improvement track.

My intention was to take the assignment closer to production-minded engineering practices: smaller and non-root runtime images, current dependencies, verified authentication boundaries, controlled inventory changes, reproducible tests, and honest documentation of residual risk. **Production-minded is not the same as production-ready.** I chose to preserve the original functional v1.0 submission and test changes separately rather than quietly change the submitted solution.

This work was iterative, with troubleshooting and code-review assistance. The results below describe checks actually observed in the development session; they do not claim an independent security audit, exhaustive penetration test, or complete production certification.

## 2. Scope and release decision

- **v1.0:** Original functional assignment preserved; no intention to replace its images or AWS deployment during this exercise.
- **v1.1 Option A:** Separate security-hardening demonstration, with intentionally restricted unsafe business mutations while a robust checkout consistency design remains outstanding.
- **Test infrastructure:** Local Docker networks (`herox-v11-network`, then `herox-option-a-network`), private environment files outside the repository, and MongoDB Atlas used for explicitly marked disposable test records.
- **Not performed or not established:** Production rollout, complete checkout workflow, end-to-end payment settlement, formal role-based admin authorization, full transaction/idempotency design, external penetration testing, or final licensing approval.

### Deliberately unavailable in Option A

- Checkout / new order creation
- Order cancellation and status mutation
- Payment processing and refunds
- Product creation, editing and deletion

The blocked routes return HTTP 403 at the relevant guard when reached with suitable authentication. Some unauthenticated customer routes return HTTP 401 first. These restrictions are an explicit trade-off, not a claim that the original workflows were fixed.

## 3. Main improvements and challenges

### 3.1 Container and dependency hardening

- Reworked backend images around Node.js 24 Alpine with production dependencies and a non-root `node` user; removed npm tooling from the runtime layer in the observed Dockerfiles.
- Built a React frontend using a Node.js build stage and Chainguard Nginx runtime with UID `65532`.
- Adapted Nginx for non-root execution using `/tmp` PID and temporary directories, then verified startup, `nginx -t`, HTTP 200 and static JS/CSS delivery.
- Encountered a default Nginx server listening on port 8080; retained separate custom configuration and verified the intended port 3000 through runtime tests.
- Rebuilt several candidates rather than overwriting the original images; used Docker Scout repeatedly to assess the selected final candidates.

### 3.2 Application compatibility and malformed identifiers

- Updated Cart and Orders code for Mongoose 9 and introduced URL ObjectId validation using `mongoose.isObjectIdOrHexString()`.
- Observed malformed Cart and Orders identifiers initially returning HTTP 500 through direct and proxied routes; candidate3 returned HTTP 400 in direct tests, and the refreshed frontend proxy also returned HTTP 400.
- Added Orders `POST /api/orders` request-body `userId` validation; candidate4 returned HTTP 400 with `Invalid user ID` for malformed input.
- Changed Category slug generation from callback-style `pre('save')` to `pre('validate')`; in-memory model validation confirmed slug generation before save.

### 3.3 Authentication and authorization

- The React Axios client already attached a JWT from localStorage. This did **not** mean Cart and Orders were protected; their route implementations initially lacked JWT enforcement.
- Added `jsonwebtoken` 9.0.2 to Cart and Orders, verified token signatures using the shared private JWT secret, and attached ownership middleware to Cart routes.
- Added Orders authentication and database-backed ownership checks for order retrieval; protected order history by authenticated user ID.
- Updated Orders-to-Cart HTTP calls to forward the verified user's Bearer token for cart retrieval, validation and cleanup.
- Added a separate 64-character cryptographically generated service token for Orders-to-Products inventory requests, with timing-safe verification on the Product stock endpoint. Private `.env` files were kept outside the repository.
- Without a verified admin identity/role mechanism, **Option A denies administrative mutations rather than pretending to implement RBAC**. Customer checkout, cancellation and payment-processing mutations were also deliberately denied.

### 3.4 Inventory correctness and checkout limitations

- Identified unsafe stock subtraction that clamped inventory to zero (`Math.max(0, ...)`) and a read-modify-save race under concurrent orders.
- Replaced the stock-subtraction path with a conditional atomic MongoDB update requiring `inventory.stock >= requested quantity`, with HTTP 409 for insufficient stock.
- Validated stock input and restricted stock mutation with service-token authentication.
- **Still unresolved:** cross-service checkout atomicity, idempotent inventory reservation/deduction, duplicate requests, reliable compensation/reconciliation, and stock-restoration behavior after cancellation. Existing helper return values could previously be ignored. These issues motivated the Option A functional restrictions; no complete saga/state machine was implemented.

## 4. Selected image inventory and scan evidence

These are **local image IDs**, not Docker Hub registry digests. The five selected images were reported by Docker Scout with **0 critical / 0 high / 0 medium / 0 low known CVEs at scan time**. A zero-CVE result is a point-in-time scanner result, not proof of absence of vulnerabilities.

| Service | Selected local tag | Local image ID (sha256) | Runtime user | Scout policy |
|---|---|---|---|---|
| User | `herox-user:1.1-candidate` | `13800f2aaec0f4bec47a3cf151e432a3a53e836ab7b4971979f8ca6d3279cbea` | `node` | 5/7 |
| Products | `herox-products:1.1-option-a` | `b341d9eb9f4df621abb6e5513d65c1df4c862c9c7d44d5ef55ddd50f3c06c791` | `node` | 5/7 |
| Cart | `herox-cart:1.1-option-a` | `9e38c26f39275ea2f57021836c121faa275eb82ceb7a763e9dcea6df3d69805e` | `node` | 5/7 |
| Orders | `herox-orders:1.1-option-a` | `49bc4c9d9cbeab7240cd429b376aaed8775694e1ddc637e505f16dae42455098` | `node` | 5/7 |
| Frontend | `herox-frontend:1.1-candidate` | `8ef2efb2ddfa16b8ed789e6f7c753e0e5401721ea1d3d9e4fdd31cb473569991` | `65532` | 5/7 |

Docker Scout reported a **B (78%) health score** for each. Indexed packages: User 131, Products 117, Cart 141, Orders 141, Frontend 49.

### Outstanding Scout policy findings

- **Copyleft-licensed packages:** 20 findings per backend image, 9 for the frontend. Examples include Alpine `busybox`, `apk-tools`, `libgcc`, and Wolfi `glibc`/`ca-certificates` components. These are license flags, not CVEs; applicable obligations must be reviewed before distribution. No legal clearance is claimed.
- **Supply-chain attestations:** Both SLSA provenance v1 and SPDX SBOM document attestations were reported missing for every selected image. Docker Scout's cached/indexed package inventory is not equivalent to attached registry attestations. Build-time attestation manifests in local build output were not accepted as satisfying the policy.
- **Policy status:** 5 of 7 policies passed; do not describe these images as policy-compliant.

## 5. Test evidence actually observed

| Area | Observed outcome | Boundary of the claim |
|---|---|---|
| Nginx | Started; configuration test passed; `/` HTTP 200; JS/CSS assets HTTP 200 | Not a browser-based full UI test |
| Initial isolated proxy | `/`, Products, Categories 200; unauthenticated `/api/auth/me` 401 | Selected routes only |
| Malformed IDs | Cart and Orders direct/proxy returned 400 after targeted changes | Does not cover every invalid input |
| Orders POST body | Malformed `userId` returned 400 / `Invalid user ID` | Not a full checkout test |
| Products service auth | Missing token 401; invalid token 403; valid token and nonexistent product 404 | No authorization penetration test |
| Inventory | Disposable stock 5 -> 2 after subtracting 3 (HTTP 200); subtracting 4 from 2 returned 409; stock remained 2 | Does not establish full concurrent-load behavior or idempotency |
| Disposable data cleanup | One test Product and one Category deleted; both matching counts 0 | Limited to unique test markers |
| Option A Orders | Checkout, cancellation and payment processing returned 403 with a short-lived signed test JWT | Synthetic JWT, not a real user session |
| Option A Products | Public listing 200; create/update/delete 403; stock without token 401 | Selected API routes only |
| Orders authenticated reads | Own history 200; other-user history 403; nonexistent order 404 | Synthetic JWT; no real customer record tested |
| Cart ownership | Other-user Cart request returned 403 | Authorized Cart retrieval not exhaustively tested |
| Final frontend on dedicated network | `/`, Products, Categories 200; Auth, Cart, Orders without JWT 401 | No full business workflow tested |
| Source integrity | `git diff -- backend/...` checks showed no tracked original application changes | Does not establish absence of untracked files |

The dedicated `herox-option-a-network` contained the selected User, Products, Cart, Orders and newly started frontend containers. Earlier test networks and containers were left intact during validation.

## 6. Practical challenges and how they were handled

1. **PowerShell command-entry mistakes:** Wildcards/asterisks appeared in file names and method calls; corrected with explicit filenames and simpler file-writing commands.
2. **Windows PowerShell versus PowerShell 7:** `ConvertFrom-Json -AsHashtable` failed in Windows PowerShell 5.1; the combined validation ran successfully under `pwsh`.
3. **Downloaded script signing warning:** The downloaded patch had a Windows internet-origin marker. The specific reviewed file was unblocked rather than making further system-wide policy changes.
4. **Repeated test containers and Docker DNS aliases:** Existing names caused conflicts, and older candidates owned aliases. A dedicated Option A network isolated the final routing tests without deleting earlier containers.
5. **Nginx non-root runtime:** Custom main configuration and explicit port routing were required, followed by live HTTP verification.
6. **Mongoose middleware changes:** Replaced legacy callback behavior and tested Category slug generation in memory.
7. **False confidence from a green build:** Added syntax checks, image scans, health checks, direct HTTP tests, proxy tests and independent database reads to distinguish build success from verified behavior.
8. **Checkout risk discovered during hardening:** Recognised that successful HTTP responses could conceal partial inventory/cart failures. Chose a restricted security demonstration rather than claiming a complete fix.

## 7. Reproducibility and evidence locations

- Isolated source: `security-improvements/v1.1/`
- Combined source validation: `security-improvements/v1.1/validate-herox-v11.ps1`
- Patch scripts: `security-improvements/v1.1/apply-herox-v11-security.ps1` and `apply-herox-option-a.ps1`
- Patch backups observed: `security-improvements/v1.1/patch-backups/20261220-210730/` and `option-a-20261220-220149/`
- Private environment files: `D:\Per\Learn\HV\HeroX-Evidence\private\` (**never commit or publish**)
- Example repeatable commands: `docker image inspect <image>`, `docker scout quickview <image>`, `docker scout policy <image>`, `docker ps`, `pwsh -NoProfile -File .\security-improvements\v1.1\validate-herox-v11.ps1`

Terminal outputs were observed in the working session. This document does not claim that all outputs were saved as standalone screenshot artifacts or that registry attestations were produced.

## 8. Outstanding risks and recommended follow-up

**Release blockers for a fully functional production application:**

1. Design idempotent checkout and stock reservations, with safe reconciliation after partial cross-service failure and repeat requests.
2. Implement trusted server-side administrator roles, authorization tests, and an appropriate identity/service-to-service trust model.
3. Complete authenticated end-to-end customer workflows and negative/security regression tests using a dedicated test database.
4. Review and reduce data exposure in API errors, validate all request bodies, and assess JWT storage in browser localStorage against XSS risk.
5. Complete license-compliance review, generate/attach verifiable SPDX SBOM and SLSA provenance, and repeat image scans at publication time.
6. Review product/category administrative surfaces beyond the selected stock endpoint; test concurrent inventory updates and cancellation behavior.
7. Decide whether and how to publish restricted Option A images with unmistakable labels; do **not** present them as a drop-in v1.0 replacement.
8. Preserve original submission and deployment evidence; treat AWS/Terraform cleanup as a separate, approved operation.

## 9. Honest conclusion

This exercise began as a DevOps deployment assignment and expanded because visible image vulnerabilities did not align with the engineering standard I wanted to demonstrate. The security track produced measurable improvements: selected images scanned with zero reported CVEs, non-root runtime users, verified API authentication boundaries, conditional stock deduction, and a clean disposable-data lifecycle. It also surfaced deeper application risks that container scans alone cannot find.

The most important engineering decision was **not** to call the system production-ready. Option A is intentionally limited, with unsafe transactional and administrative operations blocked until they can be designed and tested properly. The original v1.0 remains the functional submission; v1.1 demonstrates a security-first direction, the tests completed, and the work still outstanding.

## 10. Published v1.1 AWS validation and updated supply-chain findings

**This section supersedes earlier local-only release assumptions in sections 4, 5 and 7.** The candidate image IDs above are historical local scan evidence, not the final Docker Hub OCI index digests. The historical statement that attestations were missing applies to local candidates, not the subsequently published User v1.1 registry image.

### Registry and policy distinction

Five Docker Hub `brainstorm8mueen/herox-<service>:1.1` images were published with Buildx `--sbom=true --provenance=mode=max`. Published User index digest: `sha256:f4096c3cb66666b7f64686484414bb86d1fbc8130238fb82d18d9f4ac28a67cd`. Its registry Scout policy reported **5/7, B (78%)**: supply-chain attestations passed; 16 copyleft-licence package findings and an unapproved `node:24-alpine` / Alpine 3.25 distribution remained. This is a policy result, distinct from the image's 0C/0H/0M/0L report. Other published images' full registry policy outcomes are not asserted here. Docker Hub's repository analysis limit required CLI-based evidence for some images.

The summary chart below compares earlier **local** v1.0 images with selected **local** hardened candidates: 220 severity-rated findings versus zero reported at scan time. The original frontend also reported 15 unknown-severity findings. Counts are per image and should not be presented as 220 distinct unique CVEs.

![Docker Scout before and after](../../screenshots/security-review/docker-scout-before-after.png)

### Independent Ubuntu deployment and tests

- Separate Terraform root: `security-improvements/v1.1/terraform/`; AWS account `960346386867`, region `us-east-1`; dedicated VPC `10.30.0.0/16`, SSM access, encrypted gp3 volume, IMDSv2, and public inbound TCP 80 only.
- Initial apply: **13 added, 0 changed, 0 destroyed**. The first frontend failed to start because Nginx expected `product-service`, while the bootstrap created `products-service` (similarly `orders-service` versus `order-service`). Manual network aliases recovered the initial test environment.
- Permanent fix: explicit singular container names in `user-data.sh.tftpl`. Terraform then **replaced only the v1.1 EC2** (1 added, 0 changed, 1 destroyed); the replacement instance was `i-04a32681248a1bf80` with public IP `100.62.88.9` at testing time. Clean bootstrap started five containers without manual network alias changes.
- MongoDB: four `_vfix` databases connected and returned successful read-only pings on the replacement EC2. The dedicated database user had the four expected `readWrite` roles, without direct roles on original databases or broad admin roles in the observed role list. This is not a complete effective-permissions audit.
- Public verification: `/`, `/api/products`, `/api/categories` -> 200; `/api/auth/me` -> 401. Orders checkout, cancellation, payment, admin status and refund -> 403 using a short-lived synthetic JWT. Products listing -> 200, create/update/delete -> 403, stock without token -> 401. These selected checks do not validate real-user checkout or payment processing.
- Security limitation: public HTTP is suitable only for this temporary lab; do not transmit real user credentials over it. Atlas IP allowlisting must be updated when the EC2 public IP changes.

### Final Evidence

| Evidence | Screenshot |
|---|---|
| Docker Hub images | [View](../../screenshots/security-review/docker-hub-images.png) |
| Docker Scout comparison | [View](../../screenshots/security-review/docker-scout-before-after.png) |
| Terraform EC2 replacement | [View](../../screenshots/security-review/04-terraform-v11-replacement.png) |
| Ubuntu clean startup | [View](../../screenshots/security-review/05-ubuntu-v11-clean-start.png) |
| MongoDB isolation | [View](../../screenshots/security-review/06-mongodb-v11-isolation.png) |
| Orders restrictions | [View](../../screenshots/security-review/07a-v11-orders-security.png) |
| Products restrictions | [View](../../screenshots/security-review/07b-v11-products-security.png) |
| Public API validation | [View](../../screenshots/security-review/08-v11-public-api-validation.png) |
| Terraform cleanup | [View](../../screenshots/security-review/09-terraform-v11-destroy.png) |

### Terraform Cleanup Evidence

**Status: Completed and verified on 20 December 2026.**

After successful security validation, the isolated HeroX v1.1
Terraform environment was destroyed using a reviewed saved plan.

| Verification | Result |
|---|---|
| Terraform resources destroyed | 13 |
| Resources added | 0 |
| Resources changed | 0 |
| Terraform state | No managed resources remaining |
| Replacement EC2 | `i-04a32681248a1bf80` |
| EC2 final status | Terminated |
| Six v1.1 SSM SecureString parameters | Deleted |
| Temporary Atlas network entries | Removed, as confirmed |
| Docker Hub images | Preserved |
| GitHub security branch | Preserved |

#### Destroy Screenshot

![HeroX v1.1 Terraform cleanup](../../screenshots/security-review/09-terraform-v11-destroy.png)

The cleanup demonstrates the complete Terraform lifecycle:
provisioning, validation, troubleshooting, redeployment and destruction.

The original v1.0 Terraform infrastructure was destroyed separately.
Its cleanup evidence is documented in
[HeroX v1.0 AWS Cleanup](../../deleted_by_terraform.md).

**Remaining verification:** A final AWS residual-resource and billing
review is still required before claiming that all possible charges
have stopped.

### Historical Development Scripts

The following scripts were archived outside Git after SHA256 verification:

- `apply-herox-v11-security.ps1`
- `apply-herox-option-a.ps1`

These are historical patch utilities, not required deployment commands.

The final source code, Terraform configuration and
`validate-herox-v11.ps1` remain in the security branch.
