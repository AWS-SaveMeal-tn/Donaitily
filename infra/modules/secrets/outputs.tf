output "db_password_param_name" {
  description = "Nom du paramètre SSM pour le mot de passe RDS"
  value       = aws_ssm_parameter.db_password.name
}

output "smtp_password_param_name" {
  description = "Nom du paramètre SSM pour le mot de passe SMTP"
  value       = var.email_notifications_enabled ? aws_ssm_parameter.smtp_password[0].name : "/${var.name_prefix}/smtp_password"
}

output "backend_secret_key_param_name" {
  description = "Nom du paramètre SSM pour la SECRET_KEY backend"
  value       = aws_ssm_parameter.backend_secret_key.name
}

output "frontend_secret_key_param_name" {
  description = "Nom du paramètre SSM pour la SECRET_KEY frontend"
  value       = aws_ssm_parameter.frontend_secret_key.name
}
