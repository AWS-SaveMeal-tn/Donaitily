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

variable "frontend_sg_id" {
  description = "ID du Security Group frontend"
  type        = string
}

variable "frontend_subnet_ids" {
  description = "IDs des subnets pour l'ASG frontend (subnets publics selon le diagramme)"
  type        = list(string)
}

variable "target_group_arn" {
  description = "ARN du Target Group ALB"
  type        = string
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
  description = "Nom de la key pair EC2 (optionnel, sinon SSM)"
  type        = string
  default     = null
}

variable "app_repo_url" {
  description = "URL du dépôt Git de l'application"
  type        = string
  default     = ""
}

variable "backend_api_url" {
  description = "URL racine de l'API Backend"
  type        = string
  default     = ""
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

variable "ssm_secret_key_param" {
  description = "Nom du paramètre SSM contenant la SECRET_KEY Django frontend"
  type        = string
}

variable "cw_log_group_nginx" {
  description = "Nom du Log Group CloudWatch pour Nginx"
  type        = string
}

variable "cw_log_group_app" {
  description = "Nom du Log Group CloudWatch pour l'application frontend"
  type        = string
}

variable "cw_log_group_system" {
  description = "Nom du Log Group CloudWatch pour les logs système"
  type        = string
}
