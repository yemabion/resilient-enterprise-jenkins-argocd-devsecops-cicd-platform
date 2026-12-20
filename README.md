# Resilient Enterprise DevSecOps Platform on AWS

A Kubernetes-based DevSecOps platform that separates continuous integration from continuous delivery. Jenkins runs CI workloads on ephemeral Kubernetes agents, while Argo CD reconciles Kubernetes deployments from Git. Terraform provides the AWS infrastructure and remote-state foundation. The application is a React frontend with a Node.js/Express API.

> **Project status:** The application deployment and public API functionality were validated. The project completion record distinguishes implemented capabilities from incomplete production controls. The Jenkins-to-GitOps image handoff, image scanning/SBOM/digest promotion, rollback validation, and full disaster-recovery restore remain incomplete or unverified. Temporary infrastructure is scheduled for teardown after publication and evidence preservation.

## At a glance

| Area | Implementation in this project |
|---|---|
| Cloud | AWS, `us-east-1` |
| Infrastructure as Code | Terraform; separate bootstrap and platform configurations |
| Container platform | Amazon EKS |
| CI | Jenkins Pipeline with ephemeral Kubernetes agents |
| Build isolation | Rootless BuildKit agent container |
| Security scanning | Trivy filesystem scan for vulnerabilities, misconfigurations, and secrets |
| Container registry | Amazon ECR; frontend and backend repositories |
| Continuous delivery | Argo CD with Kustomize overlays and automated sync/self-heal/prune |
| Application | React 18 frontend and Node.js/Express backend |
| Runtime policy | Non-root containers, read-only root filesystems, dropped Linux capabilities, probes, resource requests/limits, and NetworkPolicy |
| Observability | Prometheus, Grafana, CloudWatch, Fluent Bit, and CloudTrail (per project completion record) |
| State | Versioned, AES-256-encrypted S3 state bucket with Terraform native S3 lockfile support |

## Architecture

![User-selected AWS DevSecOps platform architecture](architecture.webp)

**Diagram note — placement needs reconciliation:** This is the architecture illustration selected for the project. It labels Jenkins as a public EC2 instance, but the repository's final completion record states that the Jenkins controller actually ran inside EKS (an architectural deviation from the original private-EC2 design). Therefore, the Jenkins EC2 symbol and its placement in this illustration should be treated as the earlier/intended design, not as verified final placement. The current Terraform platform configuration also does not codify the full EKS, NAT Gateway, CloudFront, or observability stack shown in the illustration. Those components are described in the project completion record, but their full provisioning configuration is not present in this repository.

### Delivery flow

1. A developer pushes application or platform changes to this Git repository.
2. The Jenkins Pipeline checks out the revision and derives a 12-character Git commit identifier for image tagging.
3. Jenkins provisions an ephemeral Kubernetes agent pod containing Node.js, AWS CLI, Trivy, and rootless BuildKit containers.
4. Trivy scans the repository filesystem for vulnerabilities, misconfigurations, and secrets. The current command is report-oriented (`--exit-code 0`), so findings do not fail the build.
5. Jenkins installs dependencies, runs backend and frontend tests, lints when configured, and builds the frontend assets.
6. Rootless BuildKit builds the frontend and backend images and pushes them to the corresponding Amazon ECR repositories.
7. Argo CD watches the configured Git repository and Kustomize development overlay. It automatically syncs Git changes and self-heals drift in the target namespace.
8. The deployed frontend serves the React application and proxies `/api/` requests to the backend Kubernetes Service. The backend exposes `/api/health` and `/api/status`.

**Important CI/CD boundary:** The committed Jenkinsfile builds and pushes images, but it does not update the image tags in `gitops/base/deployments.yaml` or commit a new GitOps revision. The Jenkins-to-GitOps handoff is recorded as partially completed. An ECR push by itself does not change the desired image tag watched by Argo CD; a manifest update or a separately configured image automation process is still required.

## Platform components

### Jenkins CI

The Jenkinsfile selects the Kubernetes cloud named `eks-kubernetes` and inherits the `devsecops-agent` pod template. Its ephemeral agent defines:

- **Node container:** Node.js 24 Alpine for dependency installation, linting, tests, and frontend build.
- **AWS CLI container:** obtains AWS identity and authenticates to ECR using workload identity.
- **Trivy container:** scans the checked-out repository filesystem.
- **BuildKit container:** builds and pushes OCI images using rootless BuildKit.

The Jenkins Pipeline stages currently committed are checkout, filesystem security scan, backend tests, frontend tests/build, AWS identity and ECR repository checks, and image build/push. The checked-in pipeline does not contain a stage that edits or commits GitOps manifests, does not perform an image vulnerability scan, and does not generate an SBOM or perform digest-based promotion.

### Amazon EKS and workload delivery

The project completion record reports EKS, EKS Pod Identity, Argo CD, the application workloads, and supporting observability services as implemented. Jenkins controller placement is an explicit architectural deviation: the controller runs inside EKS rather than on a separate private EC2 instance.

The Argo CD Application at `argocd/applications/secure-gitops-dev.yaml` tracks this repository's `main` branch and the `gitops/overlays/dev` path. Automated sync, prune, and self-heal are enabled. The Argo CD Project limits the source repository and destination namespace to `secure-gitops-app`.

The Kustomize base declares:

- Two backend replicas and two frontend replicas.
- ClusterIP Services for both workloads.
- Readiness and liveness probes.
- CPU and memory requests and limits.
- Non-root execution and `RuntimeDefault` seccomp profiles.
- Disabled service-account token automounting for application pods.
- Read-only root filesystems, disabled privilege escalation, and dropped Linux capabilities.
- A NetworkPolicy allowing backend ingress on TCP 8080 only from frontend pods.
- An AWS Load Balancer Controller Ingress configured with an **internal** ALB and an HTTP listener.

The frontend's Nginx configuration proxies `/api/` to `backend.secure-gitops-app.svc.cluster.local:8080`. This keeps browser API calls same-origin while service-to-service traffic stays inside the cluster.

### AWS infrastructure and Terraform state

The repository has two Terraform configurations:

**`infrastructure/bootstrap/`** creates the Terraform state bucket. The checked-in configuration enables S3 versioning, AES-256 server-side encryption, S3 Block Public Access, and a bucket policy denying insecure transport. The bootstrap configuration does not declare a remote backend, so its own state is local unless separately configured by the operator.

**`infrastructure/platform/`** configures the S3 backend at `platform/terraform.tfstate` with encryption and Terraform's native S3 lockfile (`use_lockfile = true`). Its checked-in resources define a VPC (`10.20.0.0/16`), two public subnets, two private subnets across two Availability Zones, an Internet Gateway, route tables, and subnet associations.

**Reproducibility limitation:** The current `infrastructure/platform` Terraform files do not declare the EKS cluster, node groups, ECR repositories, CloudFront distribution, ALB controller, or observability add-ons described in the project completion record. Those resources are reported as implemented in the project status, but the full provisioning configuration is not present in this repository. The checked-in private route tables also do not define a NAT Gateway or private-subnet default egress route. Do not treat the current Terraform directory alone as a complete, one-command reconstruction of the deployed platform.

### Public application delivery

The project completion record reports CloudFront application delivery. The committed Kubernetes Ingress is annotated for an internal ALB, and the commit history records configuration of private ALB ingress for CloudFront. The CloudFront distribution and origin configuration are not included in the current repository, so the exact distribution/origin settings cannot be reproduced from the committed files alone.

## Security model and current limitations

The repository contains an ADR for identity and Zero Trust, a threat model, and Kubernetes workload controls. The following distinction is important:

| Control | Current evidence/status |
|---|---|
| Ephemeral Jenkins Kubernetes agents | Implemented in the Jenkinsfile pod template |
| EKS Pod Identity | Reported implemented in the project completion record; association configuration is not checked in here |
| Trivy filesystem scan | Implemented; HIGH/CRITICAL findings are non-blocking because the command uses `--exit-code 0` |
| Non-root application containers | Implemented in Kubernetes pod security contexts |
| Read-only root filesystem and dropped capabilities | Implemented in application pod security contexts |
| Backend NetworkPolicy | Implemented; backend ingress limited to frontend pods on port 8080 |
| Argo CD destination/source restrictions | Implemented in the Argo CD Project manifest |
| Keycloak OIDC, MFA, and full Jenkins RBAC | Not implemented, despite being part of the initial design |
| Jenkins private EC2 controller | Not implemented as designed; controller runs inside EKS |
| Image vulnerability scanning, SBOM, digest promotion | Remaining work |
| Jenkins-to-GitOps automated image update | Partially completed / remaining work |

The Jenkins agent's BuildKit container uses a rootless configuration, but its pod security configuration includes `Unconfined` seccomp and AppArmor profiles to support the builder. Review that exception against the cluster's security policy before describing the agent as fully hardened.

## Resilience, rollback, and disaster recovery

The design records encrypted/versioned Jenkins backups, independent recovery copies, S3 versioned Terraform state, retained container images, and tested restore procedures as desired controls. Actual completion is more limited:

- A Jenkins EBS snapshot was created successfully.
- A disposable restore volume was created during the recovery exercise.
- Full restore verification did not complete; the verification timed out.
- Cross-region disaster recovery has not been tested.
- A rollback to a previous application image was attempted, but the previous image exposed an API-routing regression. That demonstration was reverted; rollback should not be presented as successfully validated.
- Node Exporter was removed because of worker pod capacity constraints.

A backup snapshot is not proof of recoverability. Record a successful restore test, integrity verification, and measured recovery time before claiming disaster recovery is complete.

## Repository structure

```text
.
├── application/
│   ├── backend/                 # Express API, configuration, tests, Dockerfile
│   └── frontend/                # React/Vite app, tests, Nginx config, Dockerfile
├── argocd/
│   ├── applications/            # Argo CD Application definition
│   └── projects/                # Argo CD AppProject restrictions
├── docs/
│   ├── adr/                     # Architecture, identity, and DR decisions
│   ├── cost/                    # Cost controls and approval gate
│   └── validation/              # Final implementation status and gaps
├── gitops/
│   ├── base/                    # Deployments, Services, Ingress, NetworkPolicy
│   └── overlays/dev/            # Development Kustomize overlay
├── infrastructure/
│   ├── bootstrap/               # Encrypted/versioned Terraform state bucket
│   └── platform/                # VPC and subnet foundation; S3 remote backend
├── security/threat-model/       # Platform threat model
├── Jenkinsfile                 # Jenkins CI Pipeline
├── architecture.webp            # User-selected AWS architecture illustration
└── README.md
```

## Run application tests locally

Use Node.js 24 to align with the committed Jenkins agent and Docker build images.

Backend:

```bash
cd application/backend
npm ci
npm run lint --if-present
npm test
```

Frontend:

```bash
cd application/frontend
npm ci
npm run lint --if-present
npm test
npm run build
```

The backend exposes:

- `GET /api/health` — health response used by probes.
- `GET /api/status` — returns `SUCCESS`, a newly generated UUID, and a timestamp.

The frontend calls `/api/status` through Nginx in the cluster and displays the returned status and UUID.

## Terraform workflow and cost guardrails

The AWS region is `us-east-1`. Read `docs/cost/cost-plan.md` before provisioning or teardown. The project requires an explicit approval gate before any `terraform apply` or AWS resource creation. Review the plan, resources, estimated hourly/monthly cost, runtime, and cleanup commands before approving.

The bootstrap configuration creates the state bucket. The platform configuration uses that bucket as a remote backend:

```bash
# Bootstrap: create and secure the state bucket.
cd infrastructure/bootstrap
terraform init
terraform validate
terraform plan
# Apply only after reviewing the plan and approving the cost gate.
terraform apply

# Platform: initialise against the S3 backend and inspect the network foundation.
cd ../platform
terraform init
terraform validate
terraform plan
# Apply only after reviewing the plan and approving the cost gate.
terraform apply
```

The platform Terraform currently creates the VPC/network foundation described above; it does not recreate every EKS, CloudFront, or observability resource reported in the final status document.

### Teardown and retained state

Before teardown, preserve project evidence, back up Terraform state, and identify retained resources. The S3 state bucket is a bootstrap dependency for the platform backend. Do **not** delete it until the platform state has been backed up and is no longer required, all Terraform workspaces/configurations have been checked, object versions and delete markers have been reviewed, and the lockfile is confirmed unused. Deleting a versioned bucket requires deliberate handling of prior object versions, not just removal of the current object.

Use the cost plan's teardown checklist and verify resources in every AWS region. AWS Budgets and billing alerts are notifications, not spending caps.

## Further work

1. Complete a protected Jenkins-to-GitOps handoff that updates an immutable image digest and opens/reviews a Git change.
2. Add image vulnerability scanning, SBOM generation, and digest-based promotion with enforceable quality gates.
3. Complete and test rollback using a known-good image that passes API and routing tests.
4. Implement Keycloak OIDC, MFA, and least-privilege Jenkins RBAC, or revise the security design to the chosen identity provider.
5. Codify EKS, node groups, Pod Identity associations, load-balancer controller, CloudFront, and observability add-ons in version-controlled IaC.
6. Complete and document a full disaster-recovery restore, including integrity checks and measured RTO/RPO; test cross-region recovery if it remains a requirement.
7. Review BuildKit's unconfined profiles and make Trivy findings enforceable where appropriate.

## Key takeaways

This project demonstrates the foundations of a secure, GitOps-oriented delivery platform: isolated Jenkins build agents, workload identity, automated security scanning, container build and publishing, Argo CD reconciliation, restrictive Kubernetes workload settings, infrastructure as code, and explicit operational evidence. It also documents the remaining gaps rather than presenting design intentions as completed production controls.

## License

See [LICENSE](LICENSE).
