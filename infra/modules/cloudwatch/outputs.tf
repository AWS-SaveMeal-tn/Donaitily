output "log_group_names" {
  description = "Noms des Log Groups CloudWatch créés"
  value = {
    frontend_nginx = aws_cloudwatch_log_group.frontend_nginx.name
    frontend_app   = aws_cloudwatch_log_group.frontend_app.name
    backend_app    = aws_cloudwatch_log_group.backend_app.name
    system         = aws_cloudwatch_log_group.system.name
  }
}

output "alarm_names" {
  description = "Noms des alarmes CloudWatch créées"
  value = {
    backend_log_errors     = aws_cloudwatch_metric_alarm.backend_log_errors.alarm_name
    alb_unhealthy_frontend = aws_cloudwatch_metric_alarm.alb_unhealthy_frontend.alarm_name
    frontend_high_cpu      = aws_cloudwatch_metric_alarm.frontend_high_cpu.alarm_name
    alb_unhealthy_backend  = aws_cloudwatch_metric_alarm.alb_unhealthy_backend.alarm_name
    rds_unavailable        = aws_cloudwatch_metric_alarm.rds_unavailable.alarm_name
  }
}

output "dashboard_name" {
  description = "Nom du tableau de bord CloudWatch"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}
