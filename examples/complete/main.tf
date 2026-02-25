####################################
# Complete Example — VPC + EKS + RDS + IAM
####################################

terraform {
  required_version = ">= 1.5.0"
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "terraform"
      Project     = var.project_name
    }
  }
}

variable "region" { default = "us-east-1" }
variable "environment" { default = "production" }
variable "project_name" { default = "platform" }

module "vpc" {
  source             = "../../modules/vpc"
  name               = "${var.project_name}-${var.environment}"
  cidr               = "10.0.0.0/16"
  availability_zones = ["${var.region}a", "${var.region}b", "${var.region}c"]
  enable_flow_logs   = true
}

module "eks" {
  source             = "../../modules/eks"
  cluster_name       = "${var.project_name}-${var.environment}"
  cluster_version    = "1.29"
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  node_groups = {
    general = {
      instance_types = ["m5.large"]
      min_size = 2
      max_size = 6
      desired_size = 3
      labels = { role = "general" }
    }
    monitoring = {
      instance_types = ["m5.xlarge"]
      min_size = 1
      max_size = 3
      desired_size = 2
      labels = { role = "monitoring" }
    }
  }
}

module "rds" {
  source              = "../../modules/rds"
  identifier          = "${var.project_name}-${var.environment}"
  engine              = "postgres"
  engine_version      = "15.4"
  instance_class      = "db.r6g.large"
  allocated_storage   = 100
  multi_az            = true
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.isolated_subnet_ids
  allowed_cidr_blocks = module.vpc.private_subnet_cidrs
}

module "iam" {
  source                      = "../../modules/iam"
  cluster_name                = module.eks.cluster_name
  oidc_provider_arn           = module.eks.oidc_provider_arn
  oidc_provider_url           = module.eks.oidc_provider_url
  create_alb_controller_role  = true
  create_external_secrets_role = true
}

output "vpc_id" { value = module.vpc.vpc_id }
output "cluster_endpoint" { value = module.eks.cluster_endpoint }
output "database_endpoint" { value = module.rds.endpoint; sensitive = true }
output "alb_controller_role_arn" { value = module.iam.alb_controller_role_arn }
```

---

## REPO 3: k8s-security-hardening

Create a new repo called `k8s-security-hardening`. Structure:
```
README.md
gatekeeper/constraint-templates/block-privileged.yaml
gatekeeper/constraint-templates/require-resource-limits.yaml
gatekeeper/constraint-templates/restrict-image-registries.yaml
gatekeeper/constraint-templates/require-labels.yaml
gatekeeper/constraint-templates/require-probes.yaml
gatekeeper/constraints/block-privileged.yaml
gatekeeper/constraints/require-resource-limits.yaml
gatekeeper/constraints/restrict-image-registries.yaml
gatekeeper/constraints/require-labels.yaml
gatekeeper/constraints/require-probes.yaml
pod-security/restricted-namespace.yaml
pod-security/baseline-namespace.yaml
network-policies/default-deny-all.yaml
network-policies/allow-dns.yaml
network-policies/allow-prometheus.yaml
network-policies/allow-ingress-controller.yaml
rbac/developer-role.yaml
rbac/deployer-role.yaml
rbac/readonly-role.yaml
```

### README.md
```
# Kubernetes Security Hardening

OPA Gatekeeper policies, Pod Security Standards, and NetworkPolicy templates for Kubernetes clusters in DoD and regulated environments.

Applied on top of clusters provisioned by [terraform-infra-modules](https://github.com/mchichic365/terraform-infra-modules) to enforce security posture before any workloads deploy.

## Gatekeeper Policies

| Policy | What It Blocks | Why It Matters |
|--------|---------------|----------------|
| `block-privileged` | Privileged containers, host PID/network, root users | Container breakout prevention |
| `require-resource-limits` | Pods without CPU/memory limits | Prevents noisy neighbors, enables HPA |
| `restrict-image-registries` | Images from unapproved registries | Supply chain security — only ECR/Harbor |
| `require-labels` | Resources missing required labels | Traceability — every resource tied to a team and app |
| `require-probes` | Pods without readiness/liveness probes | Prevents routing traffic to unhealthy pods |

## Quick Start

    # Install Gatekeeper
    kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/v3.15.0/deploy/gatekeeper.yaml

    # Apply constraint templates first (defines the rules)
    kubectl apply -f gatekeeper/constraint-templates/

    # Then apply constraints (enforces the rules)
    kubectl apply -f gatekeeper/constraints/

    # Apply default-deny NetworkPolicies
    kubectl apply -f network-policies/default-deny-all.yaml -n <namespace>
    kubectl apply -f network-policies/allow-dns.yaml -n <namespace>

    # Apply Pod Security Standards to a namespace
    kubectl apply -f pod-security/restricted-namespace.yaml

## NetworkPolicy Strategy

Default-deny with explicit allow rules:

    default-deny-all.yaml       → Block everything
      ├── allow-dns.yaml        → Allow pods to resolve DNS
      ├── allow-prometheus.yaml → Allow metrics scraping
      └── allow-ingress-controller.yaml → Allow external traffic through ingress

## RBAC Roles

| Role | Scope | Can Do | Can't Do |
|------|-------|--------|----------|
| `developer` | Namespace | Get/list pods, logs, exec, port-forward | Create/delete deployments, modify secrets |
| `deployer` | Namespace | Create/update deployments, services, configmaps | Exec into pods, access secrets directly |
| `readonly` | Namespace | Get/list all resources | Modify anything, exec, port-forward |

## Related Projects

- [terraform-infra-modules](https://github.com/mchichic365/terraform-infra-modules) — Provisions the EKS clusters these policies protect
- [devops-pipeline-demo](https://github.com/mchichic365/devops-pipeline-demo) — CI/CD pipeline that deploys through these guardrails
- [ecs-to-eks-converter](https://github.com/mchichic365/ecs-to-eks-converter) — Migrated workloads come pre-configured with security patterns