variable "name_prefix" {
  description = "Préfixe de nommage des ressources"
  type        = string
}

variable "vpc_id" {
  description = "ID du VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "Liste des IDs de subnets publics pour l'ALB (2 AZ)"
  type        = list(string)
}

variable "alb_sg_id" {
  description = "ID du Security Group de l'ALB"
  type        = string
}
