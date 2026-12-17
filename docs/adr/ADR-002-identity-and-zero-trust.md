# ADR-002: Identity and Zero Trust Security

## Status
Accepted — initial project design.

## Context
The platform must protect Jenkins, AWS resources, build agents and
Kubernetes workloads from unauthorised access.

## Decisions
- Keycloak provides human OIDC authentication for Jenkins.
- MFA and role-based access control are required.
- Jenkins controller remains private.
- AWS Systems Manager Session Manager provides administrative access.
- No inbound SSH is required.
- Jenkins builds execute on isolated, temporary agents.
- AWS workload access uses short-lived credentials through EKS
  Pod Identity or IRSA, as appropriate.
- No long-lived AWS access keys are stored in Jenkins.
- Argo CD receives only the Kubernetes permissions it requires.
- Jenkins does not receive broad production cluster-admin privileges.

## Consequences
- Human identity and machine identity are treated separately.
- Access is restricted by identity, role and workload boundary.
- Keycloak availability becomes an identity-service dependency.
- A controlled break-glass recovery process is required.
