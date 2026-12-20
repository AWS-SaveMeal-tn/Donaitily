module "vpc" {
  source = "./modules/vpc"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  azs                  = local.azs
  public_subnet_cidrs  = var.public_subnet_cidrs
  backend_subnet_cidrs = var.backend_subnet_cidrs
  db_subnet_cidrs      = var.db_subnet_cidrs
}

module "security_groups" {
  source = "./modules/security_groups"

  name_prefix                 = local.name_prefix
  vpc_id                      = module.vpc.vpc_id
  vpc_cidr                    = var.vpc_cidr
  email_notifications_enabled = var.email_notifications_enabled
  smtp_port                   = var.smtp_port
}

# L4 — ALB
module "alb" {
  source = "./modules/alb"

  name_prefix       = local.name_prefix
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_sg_id         = module.security_groups.alb_sg_id
}

# L6 — Secrets (SSM Parameter Store SecureString)
module "secrets" {
  source = "./modules/secrets"

  name_prefix                 = local.name_prefix
  db_password                 = var.db_password
  email_notifications_enabled = var.email_notifications_enabled
  smtp_password               = var.smtp_password
}

# L6 — SNS (Alertes CloudWatch / ASG / RDS + Notifications applicatives)
module "sns" {
  source = "./modules/sns"

  name_prefix = local.name_prefix
  alert_email = var.alert_email
  asg_names = [
    module.asg_frontend.asg_name,
    module.asg_backend.asg_name,
  ]
}

# L6 — CloudWatch Logs & Alarmes
module "cloudwatch" {
  source = "./modules/cloudwatch"

  name_prefix            = local.name_prefix
  environment            = var.environment
  alb_arn_suffix         = module.alb.alb_arn_suffix
  frontend_tg_arn_suffix = module.alb.target_group_frontend_arn_suffix
  backend_tg_arn_suffix  = module.alb.target_group_backend_arn_suffix
  asg_frontend_name      = "${local.name_prefix}-asg-frontend"
  rds_instance_id        = module.rds.db_instance_id
  sns_alerts_topic_arn   = module.sns.alerts_topic_arn
}

# L4 — ASG Frontend (subnets publics selon le diagramme)
module "asg_frontend" {
  source = "./modules/asg_frontend"

  name_prefix           = local.name_prefix
  instance_type         = var.instance_type
  instance_profile_name = var.lab_instance_profile_name
  key_name              = var.key_name
  frontend_sg_id        = module.security_groups.frontend_sg_id
  frontend_subnet_ids   = module.vpc.public_subnet_ids
  target_group_arn      = module.alb.target_group_frontend_arn
  asg_min               = var.asg_min
  asg_max               = var.asg_max
  asg_desired           = var.asg_desired
  app_repo_url          = var.app_repo_url
  backend_api_url       = "http://${module.alb.alb_dns_name}"
  alb_dns_name          = module.alb.alb_dns_name
  aws_region            = var.aws_region
  ssm_secret_key_param  = module.secrets.frontend_secret_key_param_name
  cw_log_group_nginx    = module.cloudwatch.log_group_names.frontend_nginx
  cw_log_group_app      = module.cloudwatch.log_group_names.frontend_app
  cw_log_group_system   = module.cloudwatch.log_group_names.system
}

# L4 — ASG Backend (subnets privés)
module "asg_backend" {
  source = "./modules/asg_backend"

  name_prefix                 = local.name_prefix
  instance_type               = var.instance_type
  instance_profile_name       = var.lab_instance_profile_name
  key_name                    = var.key_name
  backend_sg_id               = module.security_groups.backend_sg_id
  backend_subnet_ids          = module.vpc.backend_subnet_ids
  target_group_arn            = module.alb.target_group_backend_arn
  asg_min                     = var.asg_min
  asg_max                     = var.asg_max
  asg_desired                 = var.asg_desired
  app_repo_url                = var.app_repo_url
  db_host                     = module.rds.db_address
  db_name                     = var.db_name
  db_user                     = var.db_username
  ssm_db_password_param       = module.secrets.db_password_param_name
  ssm_secret_key_param        = module.secrets.backend_secret_key_param_name
  s3_bucket_name              = var.app_bucket_name
  backup_bucket_name          = var.backup_bucket_name
  sns_app_topic_arn           = module.sns.app_notifications_topic_arn
  alb_dns_name                = module.alb.alb_dns_name
  aws_region                  = var.aws_region
  email_notifications_enabled = var.email_notifications_enabled
  smtp_host                   = var.smtp_host
  smtp_port                   = var.smtp_port
  smtp_username               = var.smtp_username
  smtp_from_email             = var.smtp_from_email
  smtp_use_tls                = var.smtp_use_tls
  smtp_use_ssl                = var.smtp_use_ssl
  ssm_smtp_password_param     = module.secrets.smtp_password_param_name
  cw_log_group_app            = module.cloudwatch.log_group_names.backend_app
  cw_log_group_system         = module.cloudwatch.log_group_names.system
}

# L5 — RDS PostgreSQL
module "rds" {
  source = "./modules/rds"

  name_prefix       = local.name_prefix
  db_subnet_ids     = module.vpc.db_subnet_ids
  db_sg_id          = module.security_groups.db_sg_id
  db_instance_class = var.db_instance_class
  db_name           = var.db_name
  db_username       = var.db_username
  db_password       = var.db_password
}

# L5 — S3 Gateway Endpoint uniquement (buckets créés via scripts/s3_setup.ps1)
# Le SCP du Learner Lab bloque s3:GetBucketObjectLockConfiguration,
# ce qui empêche le provider Terraform v5 de gérer les buckets S3.
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = module.vpc.vpc_id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids = [
    module.vpc.private_nat_route_table_id,
    module.vpc.db_route_table_id,
  ]

  tags = {
    Name = "${local.name_prefix}-s3-endpoint"
  }
}
