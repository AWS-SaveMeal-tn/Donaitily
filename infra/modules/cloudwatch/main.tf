terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

locals {
  alarm_actions = var.sns_alerts_topic_arn != "" ? [var.sns_alerts_topic_arn] : []
}

# ─── CloudWatch Log Groups (Journalisation centralisée) ───────────────────────

resource "aws_cloudwatch_log_group" "frontend_nginx" {
  name              = "/${var.name_prefix}/frontend/nginx"
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${var.name_prefix}-logs-frontend-nginx"
    Tier = "frontend"
  }
}

resource "aws_cloudwatch_log_group" "frontend_app" {
  name              = "/${var.name_prefix}/frontend/app"
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${var.name_prefix}-logs-frontend-app"
    Tier = "frontend"
  }
}

resource "aws_cloudwatch_log_group" "backend_app" {
  name              = "/${var.name_prefix}/backend/app"
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${var.name_prefix}-logs-backend-app"
    Tier = "backend"
  }
}

resource "aws_cloudwatch_log_group" "system" {
  name              = "/${var.name_prefix}/system"
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${var.name_prefix}-logs-system"
  }
}

# ─── Alarme 1 : Erreurs applicatives détectées dans les logs Backend ──────────

resource "aws_cloudwatch_log_metric_filter" "backend_errors" {
  name           = "${var.name_prefix}-backend-errors"
  pattern        = "?ERROR ?CRITICAL ?Traceback ?OperationalError"
  log_group_name = aws_cloudwatch_log_group.backend_app.name

  metric_transformation {
    name          = "BackendErrorCount"
    namespace     = "Donatily/${var.environment}"
    value         = "1"
    default_value = "0"
  }
}

resource "aws_cloudwatch_metric_alarm" "backend_log_errors" {
  alarm_name          = "${var.name_prefix}-alarm-backend-errors"
  alarm_description   = "Déclenchée dès qu'une erreur ERROR/CRITICAL/OperationalError apparaît dans les logs backend"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = aws_cloudwatch_log_metric_filter.backend_errors.metric_transformation[0].name
  namespace           = aws_cloudwatch_log_metric_filter.backend_errors.metric_transformation[0].namespace
  period              = 60
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  tags = {
    Name = "${var.name_prefix}-alarm-backend-errors"
  }
}

# ─── Alarme 2 : Instance Frontend non saine derrière l'ALB ─────────────────────

resource "aws_cloudwatch_metric_alarm" "alb_unhealthy_frontend" {
  alarm_name          = "${var.name_prefix}-alarm-alb-unhealthy-frontend"
  alarm_description   = "Déclenchée lorsqu'au moins une instance frontend devient UnHealthy derrière l'ALB"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.frontend_tg_arn_suffix
  }

  tags = {
    Name = "${var.name_prefix}-alarm-alb-unhealthy-frontend"
  }
}

# ─── Alarme 3 : CPU élevé sur l'ASG Frontend ──────────────────────────────────

resource "aws_cloudwatch_metric_alarm" "frontend_high_cpu" {
  alarm_name          = "${var.name_prefix}-alarm-frontend-high-cpu"
  alarm_description   = "Déclenchée lorsque le CPU moyen de l'ASG frontend dépasse 50% sur 1 minute"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 50
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  dimensions = {
    AutoScalingGroupName = var.asg_frontend_name
  }

  tags = {
    Name = "${var.name_prefix}-alarm-frontend-high-cpu"
  }
}

# ─── Alarme 4 : Instance Backend non saine derrière l'ALB ──────────────────────

resource "aws_cloudwatch_metric_alarm" "alb_unhealthy_backend" {
  alarm_name          = "${var.name_prefix}-alarm-alb-unhealthy-backend"
  alarm_description   = "Déclenchée lorsqu'au moins une instance backend devient UnHealthy derrière l'ALB"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.backend_tg_arn_suffix
  }

  tags = {
    Name = "${var.name_prefix}-alarm-alb-unhealthy-backend"
  }
}

# ─── Alarme 5 : Perte de connexion / panne RDS PostgreSQL ─────────────────────

resource "aws_cloudwatch_metric_alarm" "rds_unavailable" {
  alarm_name          = "${var.name_prefix}-alarm-rds-unavailable"
  alarm_description   = "Déclenchée si l'instance RDS devient indisponible (arrêtée ou mémoire critique)"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "FreeableMemory"
  namespace           = "AWS/RDS"
  period              = 60
  statistic           = "Average"
  threshold           = 1000000
  treat_missing_data  = "breaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  dimensions = {
    DBInstanceIdentifier = var.rds_instance_id
  }

  tags = {
    Name = "${var.name_prefix}-alarm-rds-unavailable"
  }
}

# ─── Tableau de bord CloudWatch (Infrastructure & Application) ─────────────────

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.name_prefix}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "ALB — Requêtes & Cibles Saines / Non Saines"
          region  = "us-east-1"
          stat    = "Sum"
          period  = 60
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "HealthyHostCount", "TargetGroup", var.frontend_tg_arn_suffix, "LoadBalancer", var.alb_arn_suffix, { stat = "Average" }],
            ["AWS/ApplicationELB", "UnHealthyHostCount", "TargetGroup", var.frontend_tg_arn_suffix, "LoadBalancer", var.alb_arn_suffix, { stat = "Maximum" }]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "ASG Frontend — CPU (%) & Erreurs Backend"
          region  = "us-east-1"
          period  = 60
          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.asg_frontend_name, { stat = "Average" }],
            ["Donatily/${var.environment}", "BackendErrorCount", { stat = "Sum" }]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          title   = "RDS PostgreSQL — CPU (%) & Connexions actives"
          region  = "us-east-1"
          period  = 60
          metrics = [
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.rds_instance_id, { stat = "Average" }],
            ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", var.rds_instance_id, { stat = "Maximum" }]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          title   = "RDS PostgreSQL — Espace disque libre & Latence"
          region  = "us-east-1"
          period  = 60
          metrics = [
            ["AWS/RDS", "FreeStorageSpace", "DBInstanceIdentifier", var.rds_instance_id, { stat = "Average" }],
            ["AWS/RDS", "ReadLatency", "DBInstanceIdentifier", var.rds_instance_id, { stat = "Average" }],
            ["AWS/RDS", "WriteLatency", "DBInstanceIdentifier", var.rds_instance_id, { stat = "Average" }]
          ]
        }
      }
    ]
  })
}
