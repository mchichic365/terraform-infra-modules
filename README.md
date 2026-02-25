# Terraform Infrastructure Modules

Reusable, production-ready Terraform modules for provisioning secure AWS infrastructure. Designed for multi-account environments with DoD/regulated workload patterns.

These modules provision the foundation that platforms like [devops-pipeline-demo](https://github.com/mchichic365/devops-pipeline-demo) deploy onto and [ecs-to-eks-converter](https://github.com/mchichic365/ecs-to-eks-converter) migrates workloads into.

## Modules

| Module | Description |
|--------|-------------|
| `vpc` | 3-tier VPC across 3 AZs — public, private, and isolated subnets with NAT Gateways, flow logs, and default-deny NACLs |
| `eks` | EKS cluster with private API endpoint, managed node groups, IRSA, OIDC provider, and cluster add-ons |
| `rds` | RDS Multi-AZ PostgreSQL/MySQL with automated backups, encryption at rest, private subnet placement |
| `iam` | IAM roles, policies, and instance profiles — least-privilege patterns with IRSA integration for EKS |

## Architecture

┌─────────────────────────────────────────────────────┐
│                      VPC Module                      │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐          │
│  │  AZ-1    │  │  AZ-2    │  │  AZ-3    │          │
│  │ Public   │  │ Public   │  │ Public   │  ← ALB   │
│  │ Private  │  │ Private  │  │ Private  │  ← EKS   │
│  │ Isolated │  │ Isolated │  │ Isolated │  ← RDS   │
│  └──────────┘  └──────────┘  └──────────┘          │
└─────────────────────────────────────────────────────┘

## Security by Default

Every module enforces security out of the box:

- **VPC** — No public IPs on private/isolated subnets, default-deny NACLs, VPC flow logs to CloudWatch
- **EKS** — Private API endpoint, envelope encryption for secrets, IRSA for pod-level IAM (no node-level credentials)
- **RDS** — Encryption at rest (KMS), no public accessibility, automated backups with 7-day retention
- **IAM** — Least-privilege policies, no wildcard permissions, IRSA trust policies scoped to specific service accounts

## Cloud Portability

| Component | AWS (This Repo) | Azure | GCP |
|-----------|---------|-------|-----|
| Network | VPC + 3-tier subnets | VNet + Subnets | VPC + Subnets |
| Kubernetes | EKS | AKS | GKE |
| Database | RDS Multi-AZ | Azure Database | Cloud SQL |
| IAM | IRSA | Workload Identity | Workload Identity |

## Related Projects

- [devops-pipeline-demo](https://github.com/mchichic365/devops-pipeline-demo) — CI/CD pipeline that deploys onto this infrastructure
- [ecs-to-eks-converter](https://github.com/mchichic365/ecs-to-eks-converter) — Migrates ECS workloads into EKS clusters provisioned by these modules
- [k8s-security-hardening](https://github.com/mchichic365/k8s-security-hardening) — Security policies applied to EKS clusters after provisioning
