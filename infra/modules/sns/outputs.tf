output "alerts_topic_arn" {
  description = "ARN du topic SNS pour les alertes CloudWatch et ASG"
  value       = aws_sns_topic.alerts.arn
}

output "app_notifications_topic_arn" {
  description = "ARN du topic SNS pour les notifications applicatives"
  value       = aws_sns_topic.app_notifications.arn
}
