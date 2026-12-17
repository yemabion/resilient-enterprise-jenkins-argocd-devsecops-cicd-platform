# ADR-003: Disaster Recovery and Resilience

## Status
Accepted — initial project design.

## Context
The platform must recover from Jenkins failure, configuration loss,
backup corruption and infrastructure failure.

## Decisions
- Jenkins configuration is managed as code using JCasC.
- Pipeline definitions are version-controlled.
- Jenkins backups are encrypted and versioned.
- Recovery copies are kept independently of the Jenkins host.
- Terraform state uses S3 versioning and native state locking.
- Critical container images are retained and replicated where required.
- Git and GitOps repositories preserve deployment history.
- Recovery procedures are tested in a separate environment.
- Backup integrity is verified before restoration.
- Recovery time and recovery point objectives are documented and measured.

## Consequences
- Recovery is not dependent on a single Jenkins server or backup copy.
- Restoration requires documented identity, encryption-key and
  infrastructure dependencies.
- Recovery claims must be supported by actual restore tests.
