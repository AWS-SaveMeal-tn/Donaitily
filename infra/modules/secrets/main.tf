terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
    random = {
      source = "hashicorp/random"
    }
  }
}

resource "random_password" "backend_secret_key" {
  length  = 48
  special = false
}

resource "random_password" "frontend_secret_key" {
  length  = 48
  special = false
}

resource "aws_ssm_parameter" "db_password" {
  name        = "/${var.name_prefix}/db_password"
  description = "Mot de passe PostgreSQL RDS pour Donatily"
  type        = "SecureString"
  value       = var.db_password

  tags = {
    Name = "${var.name_prefix}-db-password"
  }
}

resource "aws_ssm_parameter" "smtp_password" {
  count = var.email_notifications_enabled ? 1 : 0
  name        = "/${var.name_prefix}/smtp_password"
  description = "Mot de passe d'application SMTP pour les e-mails Donatily"
  type        = "SecureString"
  value       = var.smtp_password

  lifecycle {
    precondition {
      condition     = length(trimspace(var.smtp_password)) > 0
      error_message = "smtp_password doit être renseigné quand email_notifications_enabled est true."
    }
  }

  tags = {
    Name = "${var.name_prefix}-smtp-password"
  }
}

resource "aws_ssm_parameter" "backend_secret_key" {
  name        = "/${var.name_prefix}/backend_secret_key"
  description = "Django SECRET_KEY du Backend Donatily"
  type        = "SecureString"
  value       = random_password.backend_secret_key.result

  tags = {
    Name = "${var.name_prefix}-backend-secret-key"
  }
}

resource "aws_ssm_parameter" "frontend_secret_key" {
  name        = "/${var.name_prefix}/frontend_secret_key"
  description = "Django SECRET_KEY du Frontend Donatily"
  type        = "SecureString"
  value       = random_password.frontend_secret_key.result

  tags = {
    Name = "${var.name_prefix}-frontend-secret-key"
  }
}
