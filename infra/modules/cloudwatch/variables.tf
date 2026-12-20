variable "name_prefix" {
  description = "Préfixe de nommage des ressources"
  type        = string
}

variable "environment" {
  description = "Environnement (dev ou prod)"
  type        = string
}

variable "log_retention_days" {
  description = "Durée de rétention des journaux dans CloudWatch Logs (jours)"
  type        = number
  default     = 7
}

variable "alb_arn_suffix" {
  description = "ARN suffix de l'ALB pour les métriques CloudWatch"
  type        = string
}

variable "frontend_tg_arn_suffix" {
  description = "ARN suffix du Target Group frontend"
  type        = string
}

variable "backend_tg_arn_suffix" {
  description = "ARN suffix du Target Group backend"
  type        = string
  default     = ""
}

variable "asg_frontend_name" {
  description = "Nom de l'Auto Scaling Group frontend"
  type        = string
}

variable "rds_instance_id" {
  description = "Identifiant de l'instance RDS PostgreSQL"
  type        = string
  default     = ""
}

variable "sns_alerts_topic_arn" {
  description = "ARN du topic SNS pour l'envoi des alertes par e-mail"
  type        = string
  default     = ""
}
