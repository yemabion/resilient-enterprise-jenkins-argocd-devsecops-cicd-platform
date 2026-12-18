# AWS Cost Plan

## Project Region
us-east-1

## Cost-Creating Components

| Component | Potential Cost Driver |
|---|---|
| Amazon EKS | Cluster control plane and worker compute |
| EC2 | Jenkins controller and supporting services |
| EBS | Persistent volumes and instance disks |
| Application Load Balancer | Hourly use and capacity units |
| NAT Gateway | Hourly charge and data processing |
| ECR | Image storage and data transfer |
| S3 | Terraform state and backup storage |
| KMS | Key usage and requests |
| CloudWatch | Logs, metrics, dashboards and retention |
| Keycloak | Compute, storage and networking |
| Cross-region recovery | Replication and data transfer |
| Route 53 | Hosted zones and DNS queries, if used |

## Cost Controls
1. Use small, justified instance sizes for the lab.
2. Avoid unnecessary NAT Gateways and load balancers.
3. Apply ECR lifecycle policies.
4. Set CloudWatch log retention.
5. Review EBS volumes and snapshots.
6. Stop or destroy temporary resources when not in use.
7. Use AWS Budgets and billing alerts.
8. Review Terraform plans before every apply.
9. Keep bootstrap, platform and application Terraform states separate.
10. Verify resources in every region during teardown.

## Mandatory Approval Gate
No Terraform apply or AWS resource creation without explicit approval.

Before approval, document:
- Resources to be created.
- Estimated hourly and monthly costs.
- Main cost drivers.
- Expected runtime.
- Cleanup commands and retained resources.

AWS Budgets and billing alerts are notifications, not hard spending limits.

## Teardown Requirements
- Destroy temporary compute and networking resources.
- Remove unused EKS clusters and node groups.
- Remove unused load balancers, NAT Gateways and EBS volumes.
- Apply ECR retention and cleanup policies.
- Verify resources across all regions.
- Explicitly document retained S3 state, backups and KMS keys.
