terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

# Topic SNS pour les alertes d'infrastructure (CloudWatch + ASG)
resource "aws_sns_topic" "alerts" {
  name = "${var.name_prefix}-alerts"

  tags = {
    Name = "${var.name_prefix}-alerts"
  }
}

resource "aws_sns_topic_subscription" "alerts_email" {
  count = var.alert_email != "" ? 1 : 0

  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Topic SNS pour les notifications applicatives Donatily
resource "aws_sns_topic" "app_notifications" {
  name = "${var.name_prefix}-app-notifications"

  tags = {
    Name = "${var.name_prefix}-app-notifications"
  }
}

resource "aws_sns_topic_subscription" "app_notifications_email" {
  count = var.alert_email != "" ? 1 : 0

  topic_arn = aws_sns_topic.app_notifications.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Notifications ASG uniquement en cas d'erreur de lancement/arrêt (évite le spam lors du scaling normal ;
# la perte d'instance est déjà alertée par l'alarme CloudWatch UnHealthyHostCount / HealthyHostCount).
resource "aws_autoscaling_notification" "asg_events" {
  count = length(var.asg_names) > 0 ? 1 : 0

  group_names = var.asg_names

  notifications = [
    "autoscaling:EC2_INSTANCE_LAUNCH_ERROR",
    "autoscaling:EC2_INSTANCE_TERMINATE_ERROR",
  ]

  topic_arn = aws_sns_topic.alerts.arn
}
