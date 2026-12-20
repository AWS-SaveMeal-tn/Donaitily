# Donatily — Infrastructure Terraform

**Donatily** est une plateforme SaaS de redistribution de produits invendus (Tunisie).

## Architecture

```
Internet
   ↓
IGW → ALB (public subnets, 2 AZ)
         ↓
   ASG Frontend (public subnets, 2 AZ) — nginx
         ↓
   ASG Backend (private subnets, 2 AZ) — API :8080
      ├──→ RDS PostgreSQL (private DB subnets, Single-AZ, no public access)
      ├──→ S3 Gateway Endpoint → S3 app bucket and backup bucket
      └──→ NAT Gateway (public subnet, AZ-a) → Internet (outbound only)
```

## Modules

| Module | Livrable | Rôle |
|---|---|---|
| `modules/vpc` | L3 | VPC, subnets multi-AZ, IGW, NAT GW, tables de routage |
| `modules/security_groups` | L3 | SG: ALB / frontend / backend / DB |
| `modules/alb` | L4 | Application Load Balancer + Target Group + Listener |
| `modules/asg_frontend` | L4 | Launch Template + ASG frontend (subnets publics) |
| `modules/asg_backend` | L4 | Launch Template + ASG backend (subnets privés) |
| `modules/rds` | L5 | RDS PostgreSQL 17, private subnet group, backups automatiques (7 jours) |
| `modules/s3` | L5 | Buckets S3 app + backup, S3 Gateway Endpoint |

## Déploiement

```powershell
cd infra
copy terraform.tfvars.example terraform.tfvars
# Éditer terraform.tfvars : définir db_password et les valeurs SMTP nécessaires
terraform init -upgrade
terraform plan
terraform apply
```

## Notifications e-mail Gmail via SMTP

Pour activer l'envoi SMTP, renseignez les paramètres suivants dans le fichier local `terraform.tfvars` (ignoré par Git) :

```hcl
email_notifications_enabled = true
smtp_host                    = "smtp.gmail.com"
smtp_port                    = 587
smtp_username                = "votre-adresse@gmail.com"
smtp_from_email              = "votre-adresse@gmail.com"
smtp_password                = "votre-mot-de-passe-d-application"
smtp_use_tls                 = true
smtp_use_ssl                 = false
```

Terraform crée alors le paramètre `/<project_name>-<environment>/smtp_password` comme **SecureString** dans Systems Manager Parameter Store. Au démarrage, l'instance backend le lit avec `LabInstanceProfile`, puis écrit les réglages dans son `.env` avec les permissions `0600`. Le script n'active pas le traçage shell afin de ne pas imprimer les secrets dans les journaux de démarrage.

**Attention :** `.gitignore` exclut `terraform.tfvars` et le state du dépôt, mais le mot de passe reste enregistré en clair dans le state Terraform local. `sensitive = true` masque certaines sorties, mais ne chiffre pas le state. Ne commitez ni ne partagez `terraform.tfstate`; protégez-le sur votre poste. Si vous ne pouvez pas accepter cette exposition, créez le SecureString manuellement dans SSM et ne fournissez pas le mot de passe à Terraform.

Le backend a besoin d'une sortie réseau vers `smtp.gmail.com:587` (via la passerelle NAT). Lorsque l'option est activée, son groupe de sécurité autorise uniquement le port SMTP configuré en sortie; le CIDR reste `0.0.0.0/0`, car un groupe de sécurité ne filtre pas par nom DNS.

`terraform apply` met à jour le Launch Template, mais ne relance pas automatiquement `user_data` sur les instances déjà en service. Pour les mettre à jour, démarrez un **Instance refresh** sur l'Auto Scaling Group backend après avoir appliqué Terraform. Laissez `email_notifications_enabled = false` pour ne pas lire le paramètre ni activer l'envoi d'e-mails.

## Base de données et sauvegardes

RDS utilise PostgreSQL 17, est chiffré, privé et configuré en **Single-AZ** (`multi_az = false`). Le paramètre `backup_retention_period = 7` active les sauvegardes automatisées RDS avec une fenêtre de sauvegarde entre 03:00 et 04:00 UTC. AWS gère ces sauvegardes; elles permettent la restauration à un instant donné pendant la période de rétention et ne sont pas des fichiers SQL dans le bucket du projet.

En complément, chaque instance backend configure une tâche `pg_dump` quotidienne à 02:00 UTC qui compresse la base et téléverse le fichier dans `rds-backups/` du bucket S3. Le bucket est chiffré côté serveur, versionné et configure une expiration des versions courantes après 90 jours. Cette tâche est installée par instance backend, donc plusieurs instances peuvent produire des dumps le même jour.

**Limites actuelles à connaître :** la configuration RDS a `skip_final_snapshot = true` et aucune protection contre la suppression. Détruire l'instance supprime donc les sauvegardes automatisées associées; conserver un snapshot final exige de changer cette configuration avant destruction. En outre, le script d'installation tente d'installer `pg_dump` 16, puis 15, alors que le serveur est PostgreSQL 17. Un client `pg_dump` d'une version majeure plus ancienne ne peut pas garantir le dump d'un serveur plus récent; corrigez/validez la version du client et testez réellement une restauration avant de compter sur les dumps S3.

## Vérifications

```powershell
# URL de l'application
terraform output alb_url

# Health check ALB
$alb = terraform output -raw alb_dns_name
curl "http://$alb/health"
```

## Destruction

```powershell
.\scripts\destroy.ps1
```

> **Note Learner Lab** : Le state est local. Renouveler les credentials AWS dans `~/.aws/credentials` à chaque session.
