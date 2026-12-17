# ADR-001: Platform Architecture

## Status
Accepted — initial project design.

## Context
The platform requires a secure, resilient and automated software delivery
environment using separate CI and CD tools.

## Decisions
- AWS is the cloud platform.
- Terraform manages infrastructure as code.
- Jenkins performs Continuous Integration.
- Argo CD performs Continuous Delivery using GitOps.
- Amazon EKS hosts application workloads.
- Amazon ECR stores container images.
- Application workloads and Jenkins remain in private subnets.
- Public application traffic enters through an Application Load Balancer.
- Jenkins does not directly deploy to production Kubernetes workloads.
- GitOps is the source of truth for deployed application state.

## Consequences
- CI and CD responsibilities are separated.
- Deployment changes are auditable through Git.
- Kubernetes infrastructure introduces additional operational and cost
  considerations.
