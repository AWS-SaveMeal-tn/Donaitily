variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "email_notifications_enabled" {
  description = "Autorise le trafic SMTP sortant du backend uniquement si les e-mails sont activés"
  type        = bool
  default     = false
}

variable "smtp_port" {
  description = "Port TCP du serveur SMTP"
  type        = number
  default     = 587
}
