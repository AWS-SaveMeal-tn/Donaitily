variable "name_prefix" {
  description = "Préfixe de nommage des ressources"
  type        = string
}

variable "alert_email" {
  description = "Adresse e-mail administrateur recevant les alertes SNS (CloudWatch, ASG, RDS)"
  type        = string
  default     = ""
}

variable "asg_names" {
  description = "Liste des Auto Scaling Groups surveillés par SNS"
  type        = list(string)
  default     = []
}
