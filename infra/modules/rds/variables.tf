variable "name_prefix" {
  description = "Préfixe de nommage"
  type        = string
}

variable "db_subnet_ids" {
  description = "IDs des subnets DB pour le subnet group RDS"
  type        = list(string)
}

variable "db_sg_id" {
  description = "ID du Security Group de la base de données"
  type        = string
}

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
