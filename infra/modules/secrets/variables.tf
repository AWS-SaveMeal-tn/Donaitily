variable "name_prefix" {
  description = "Préfixe de nommage des paramètres SSM"
  type        = string
}

variable "db_password" {
  description = "Mot de passe RDS (stocké en SecureString dans SSM Parameter Store)"
  type        = string
  sensitive   = true
}

variable "email_notifications_enabled" {
  description = "Crée le paramètre SSM SMTP uniquement si les e-mails sont activés"
  type        = bool
  default     = false
}

variable "smtp_password" {
  description = "Mot de passe d'application SMTP (stocké en SecureString dans SSM Parameter Store)"
  type        = string
  sensitive   = true
  default     = ""
}
