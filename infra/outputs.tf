output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "backend_subnet_ids" {
  value = module.vpc.backend_subnet_ids
}

output "db_subnet_ids" {
  value = module.vpc.db_subnet_ids
}

output "nat_gateway_id" {
  description = "ID de la NAT Gateway classique"
  value       = module.vpc.nat_gateway_id
}

output "security_group_ids" {
  value = {
    alb      = module.security_groups.alb_sg_id
    frontend = module.security_groups.frontend_sg_id
    backend  = module.security_groups.backend_sg_id
    db       = module.security_groups.db_sg_id
  }
}

# L4 — ALB
output "alb_dns_name" {
  description = "DNS de l'ALB — point d'entrée public de l'application"
  value       = module.alb.alb_dns_name
}

output "alb_url" {
  description = "URL HTTP de l'application"
  value       = "http://${module.alb.alb_dns_name}"
}

# L4 — ASG
output "asg_frontend_name" {
  value = module.asg_frontend.asg_name
}

output "asg_backend_name" {
  value = module.asg_backend.asg_name
}

# L5 — RDS
output "db_endpoint" {
  description = "Endpoint RDS (host:port)"
  value       = module.rds.db_endpoint
  sensitive   = true
}

output "db_address" {
  description = "Adresse RDS (host uniquement)"
  value       = module.rds.db_address
  sensitive   = true
}

# L5 — S3 (buckets gérés via scripts/s3_setup.ps1 — SCP Learner Lab)
output "app_bucket_name" {
  description = "Nom du bucket S3 applicatif (créé via s3_setup.ps1)"
  value       = var.app_bucket_name
}

output "backup_bucket_name" {
  description = "Nom du bucket S3 de sauvegarde RDS (créé via s3_setup.ps1)"
  value       = var.backup_bucket_name
}

output "s3_endpoint_id" {
  description = "ID du S3 Gateway Endpoint"
  value       = aws_vpc_endpoint.s3.id
}

# L6 — CloudWatch & Secrets
output "cloudwatch_log_groups" {
  description = "Noms des Log Groups CloudWatch"
  value       = module.cloudwatch.log_group_names
}

output "cloudwatch_alarms" {
  description = "Noms des alarmes CloudWatch"
  value       = module.cloudwatch.alarm_names
}

output "sns_topics" {
  description = "ARNs des topics SNS (alertes infrastructure et notifications applicatives)"
  value = {
    alerts            = module.sns.alerts_topic_arn
    app_notifications = module.sns.app_notifications_topic_arn
  }
}

output "ssm_secret_parameters" {
  description = "Noms des paramètres SSM SecureString"
  value = merge(
    {
      db_password         = module.secrets.db_password_param_name
      backend_secret_key  = module.secrets.backend_secret_key_param_name
      frontend_secret_key = module.secrets.frontend_secret_key_param_name
    },
    var.email_notifications_enabled ? {
      smtp_password = module.secrets.smtp_password_param_name
    } : {}
  )
}
