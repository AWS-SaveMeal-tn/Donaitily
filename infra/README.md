# Donatily — Infrastructure Terraform

**Donatily** est une plateforme SaaS de redistribution de produits invendus (Tunisie).

## Architecture

```
Internet → IGW → ALB (public, 2 AZ)
                  ↓
       ASG Frontend (public subnets, 2 AZ) — nginx
                  ↓
       ASG Backend (private subnets, 2 AZ) — API :8080
                  ↓ via NAT GW (AZ-a)
       S3 Gateway Endpoint ──→ S3 (app + backup)
                  ↓
       RDS PostgreSQL (private DB subnets, AZ-a/b)
                  ↓
       S3 Backup
```

## Modules

| Module | Livrable | Rôle |
|---|---|---|
| `modules/vpc` | L3 | VPC, subnets multi-AZ, IGW, NAT GW, tables de routage |
| `modules/security_groups` | L3 | SG: ALB / frontend / backend / DB |
| `modules/compute_app` | L3 | Instance EC2 frontend de test |
| `modules/alb` | L4 | Application Load Balancer + Target Group + Listener |
| `modules/asg_frontend` | L4 | Launch Template + ASG frontend (subnets publics) |
| `modules/asg_backend` | L4 | Launch Template + ASG backend (subnets privés) |
| `modules/rds` | L5 | RDS PostgreSQL, subnet group, backups automatiques |
| `modules/s3` | L5 | Buckets S3 app + backup, S3 Gateway Endpoint |

## Déploiement

```powershell
cd infra
copy terraform.tfvars.example terraform.tfvars
# Éditer terraform.tfvars : définir db_password
terraform init -upgrade
terraform plan
terraform apply
```

## Vérifications

```powershell
# URL de l'application
terraform output alb_url

# Connexion SSM à l'instance de test L3
terraform output ssm_connect

# Health check ALB
$alb = terraform output -raw alb_dns_name
curl "http://$alb/health"
```

## Destruction

```powershell
.\scripts\destroy.ps1
```

> **Note Learner Lab** : Le state est local. Renouveler les credentials AWS dans `~/.aws/credentials` à chaque session.
