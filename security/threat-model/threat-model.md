# Platform Threat Model

## 1. Scope
Secure Enterprise-Grade DevSecOps Multitool CI/CD Pipeline
(Jenkins CI, Argo CD GitOps CD), and Disaster Recovery Platform on AWS.

Region: us-east-1

## 2. Critical Assets
- Application source code and Git history.
- Jenkins controller configuration and credentials.
- Temporary Jenkins build agents.
- Container images and image digests in Amazon ECR.
- Kubernetes workloads and cluster configuration.
- Terraform state and infrastructure credentials.
- Keycloak identity configuration and user sessions.
- GitOps manifests and deployment history.
- Disaster recovery backups and encryption keys.

## 3. Trust Boundaries
- Developer workstation to GitHub.
- GitHub to Jenkins webhook/API.
- Jenkins controller to ephemeral build agents.
- Build agents to ECR.
- Jenkins CI to protected GitOps repository.
- Argo CD to GitOps repository.
- Argo CD to Kubernetes API.
- Public users to application load balancer.
- Administrators to private infrastructure through SSM.
- Backup services to isolated recovery storage.

## 4. Principal Threats and Controls

| Threat | Planned Control |
|---|---|
| Unauthorised Jenkins access | Private access, Keycloak OIDC, MFA and RBAC |
| Compromised build agent | Ephemeral agents, non-root execution and isolation |
| AWS credential theft | Short-lived workload identity; no stored IAM user keys |
| Malicious dependencies | Dependency scanning and pinned versions |
| Vulnerable container images | Trivy scanning and ECR image scanning |
| Image substitution | Immutable tags and digest-based deployment |
| Unauthorised deployment | Protected GitOps branches and reviewed changes |
| Kubernetes privilege escalation | RBAC, Pod Security and NetworkPolicies |
| Secret exposure | Secrets Manager and restricted secret access |
| Terraform state compromise | Encrypted, versioned S3 state and restricted IAM |
| Backup corruption | Versioning, integrity checks and independent copies |
| Regional infrastructure failure | Documented recovery and cross-region strategy |

## 5. Security Principles
- Least privilege.
- Explicit authentication and authorisation.
- Separation of human and workload identities.
- Private infrastructure wherever practical.
- Encryption in transit and at rest.
- Immutable, traceable release artifacts.
- Auditable deployment changes.
- Tested disaster recovery.

## 6. Residual Risks
- Keycloak availability affects human authentication.
- EKS and Jenkins introduce operational complexity.
- Misconfigured IAM or Kubernetes RBAC can expose resources.
- Backups may be unusable unless restoration is tested.
- Cross-region recovery introduces additional cost.

## 7. Validation Evidence
Controls are design intentions until implemented and tested.
Record actual test results, exceptions and remediation evidence.
