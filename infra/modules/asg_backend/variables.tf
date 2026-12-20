variable "name_prefix" {
  description = "Préfixe de nommage"
  type        = string
}

variable "instance_type" {
  description = "Type d'instance EC2"
  type        = string
}

variable "instance_profile_name" {
  description = "Nom de l'instance profile IAM"
  type        = string
}

variable "backend_sg_id" {
  description = "ID du Security Group backend"
  type        = string
}

variable "backend_subnet_ids" {
  description = "IDs des subnets privés pour l'ASG backend"
  type        = list(string)
}

variable "asg_min" {
  description = "Capacité minimale de l'ASG"
  type        = number
  default     = 1
}

variable "asg_max" {
  description = "Capacité maximale de l'ASG"
  type        = number
  default     = 3
}

variable "asg_desired" {
  description = "Capacité désirée de l'ASG"
  type        = number
  default     = 2
}

variable "db_host" {
  description = "Adresse de la base de données (passée au user_data)"
  type        = string
  default     = ""
}

variable "s3_bucket_name" {
  description = "Nom du bucket S3 applicatif (passé au user_data)"
  type        = string
  default     = ""
}

variable "key_name" {
  description = "Nom de la key pair EC2 (optionnel)"
  type        = string
  default     = null
}

variable "target_group_arn" {
  description = "ARN du Target Group backend sur l'ALB"
  type        = string
  default     = null
}

variable "app_repo_url" {
  description = "URL du dépôt Git de l'application"
  type        = string
  default     = ""
}

variable "db_name" {
  description = "Nom de la base de données"
  type        = string
  default     = "donatily"
}

variable "db_user" {
  description = "Utilisateur PostgreSQL"
  type        = string
  default     = "donatily_admin"
}

variable "ssm_db_password_param" {
  description = "Nom du paramètre SSM contenant le mot de passe PostgreSQL"
  type        = string
}

variable "ssm_secret_key_param" {
  description = "Nom du paramètre SSM contenant la SECRET_KEY Django backend"
  type        = string
}

variable "cw_log_group_app" {
  description = "Nom du Log Group CloudWatch pour les logs applicatifs backend"
  type        = string
}

variable "cw_log_group_system" {
  description = "Nom du Log Group CloudWatch pour les logs système"
  type        = string
}

variable "alb_dns_name" {
  description = "DNS de l'ALB"
  type        = string
  default     = ""
}

variable "aws_region" {
  description = "Région AWS"
  type        = string
  default     = "us-east-1"
}

variable "backup_bucket_name" {
  description = "Nom du bucket S3 pour les sauvegardes RDS"
  type        = string
  default     = ""
}

variable "sns_app_topic_arn" {
  description = "ARN du topic SNS pour les notifications applicatives"
  type        = string
  default     = ""
}

variable "email_notifications_enabled" {
  description = "Active les notifications e-mail SMTP de l'application"
  type        = bool
  default     = false
}

variable "smtp_host" {
  description = "Serveur SMTP"
  type        = string
  default     = ""
}

variable "smtp_port" {
  description = "Port SMTP"
  type        = number
  default     = 587
}

variable "smtp_username" {
  description = "Nom d'utilisateur SMTP"
  type        = string
  default     = ""
}

variable "smtp_from_email" {
  description = "Adresse expéditeur des e-mails"
  type        = string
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

variable "ssm_smtp_password_param" {
  description = "Nom du paramètre SSM SecureString contenant le mot de passe SMTP"
  type        = string
}
