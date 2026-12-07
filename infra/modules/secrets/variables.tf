variable "name_prefix" {
  description = "Préfixe de nommage des paramètres SSM"
  type        = string
}

variable "db_password" {
  description = "Mot de passe RDS (stocké en SecureString dans SSM Parameter Store)"
  type        = string
  sensitive   = true
}
