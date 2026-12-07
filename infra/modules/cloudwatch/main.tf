terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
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
  pattern        = "?ERROR ?CRITICAL ?Traceback"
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
  alarm_description   = "Déclenchée dès qu'une erreur ERROR/CRITICAL apparaît dans les logs backend"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = aws_cloudwatch_log_metric_filter.backend_errors.metric_transformation[0].name
  namespace           = aws_cloudwatch_log_metric_filter.backend_errors.metric_transformation[0].namespace
  period              = 60
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"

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

  dimensions = {
    AutoScalingGroupName = var.asg_frontend_name
  }

  tags = {
    Name = "${var.name_prefix}-alarm-frontend-high-cpu"
  }
}
