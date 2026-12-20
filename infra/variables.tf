############################
# Général
############################
variable "aws_region" {
  description = "Région AWS (imposée par le Learner Lab)"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Préfixe utilisé pour nommer toutes les ressources"
  type        = string
  default     = "donatily"
}

variable "environment" {
  description = "dev ou prod (influence la capacité des ASG)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment doit valoir \"dev\" ou \"prod\"."
  }
}

############################
# Réseau
############################
variable "vpc_cidr" {
  description = "CIDR du VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Nombre d'AZ utilisées (2 : AZ-a et AZ-b)"
  type        = number
  default     = 2
}

variable "public_subnet_cidrs" {
  description = "Sous-réseaux publics (ALB + Frontend), un par AZ"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "backend_subnet_cidrs" {
  description = "Sous-réseaux privés backend, un par AZ"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

variable "db_subnet_cidrs" {
  description = "Sous-réseaux privés base de données, un par AZ (le DB subnet group RDS exige 2 AZ)"
  type        = list(string)
  default     = ["10.0.31.0/24", "10.0.32.0/24"]
}


############################
# IAM (Learner Lab : rôles préexistants uniquement)
############################
variable "lab_instance_profile_name" {
  description = "Instance profile préexistant attaché aux EC2"
  type        = string
  default     = "LabInstanceProfile"
}

variable "key_name" {
  description = "Key pair EC2 optionnelle. Laisser vide : accès via SSM uniquement"
  type        = string
  default     = null
}

############################
# Compute / Auto Scaling
############################
variable "instance_type" {
  description = "Type d'instance des ASG frontend et backend"
  type        = string
  default     = "t2.micro"
}


############################
# Application (utilisé par user_data)
############################
variable "app_repo_url" {
  description = "URL Git du monorepo cloné par user_data"
  type        = string
  default     = ""
}

############################
# E-mail applicatif (SMTP)
############################
variable "email_notifications_enabled" {
  description = "Active les notifications e-mail SMTP de l'application"
  type        = bool
  default     = false
}

variable "smtp_host" {
  description = "Serveur SMTP (ex. smtp.gmail.com)"
  type        = string
  default     = ""
}

variable "smtp_port" {
  description = "Port SMTP"
  type        = number
  default     = 587
}

variable "smtp_username" {
  description = "Nom d'utilisateur SMTP (adresse Gmail)"
  type        = string
  default     = ""
}

variable "smtp_from_email" {
  description = "Adresse expéditeur des e-mails"
  type        = string
  default     = ""
}

variable "smtp_password" {
  description = "Mot de passe d'application SMTP (stocké dans SSM SecureString)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "smtp_use_tls" {
  description = "Utilise STARTTLS pour SMTP"
  type        = bool
  default     = true
}

variable "smtp_use_ssl" {
  description = "Utilise SSL implicite pour SMTP"
  type        = bool
  default     = false
}

############################
# Auto Scaling
############################
variable "asg_min" {
  description = "Capacité minimale des ASG (2 requis pour la haute disponibilité §5.2)"
  type        = number
  default     = 2
}

variable "asg_max" {
  description = "Capacité maximale des ASG"
  type        = number
  default     = 3
}

variable "asg_desired" {
  description = "Capacité désirée des ASG"
  type        = number
  default     = 2
}

############################
# RDS
############################
variable "db_instance_class" {
  description = "Classe d'instance RDS"
  type        = string
  default     = "db.t3.micro"
}

variable "db_name" {
  description = "Nom de la base de données"
  type        = string
  default     = "donatily"
}

variable "db_username" {
  description = "Nom d'utilisateur RDS"
  type        = string
  default     = "donatily_admin"
}

variable "db_password" {
  description = "Mot de passe RDS (sensible)"
  type        = string
  sensitive   = true
}

############################
# S3 (géré hors Terraform — SCP Learner Lab)
############################
variable "app_bucket_name" {
  description = "Nom du bucket S3 applicatif (créé via scripts/s3_setup.ps1)"
  type        = string
  default     = ""
}

variable "backup_bucket_name" {
  description = "Nom du bucket S3 backup (créé via scripts/s3_setup.ps1)"
  type        = string
  default     = ""
}

############################
# SNS (Alertes & Notifications)
############################
variable "alert_email" {
  description = "Adresse e-mail administrateur pour recevoir les alertes CloudWatch, ASG, RDS et notifications SNS"
  type        = string
  default     = ""
}
