output "alb_id" {
  description = "ID de l'Application Load Balancer"
  value       = aws_lb.this.id
}

output "alb_arn" {
  description = "ARN de l'Application Load Balancer"
  value       = aws_lb.this.arn
}

output "alb_arn_suffix" {
  description = "ARN suffix de l'ALB (utilisé par CloudWatch)"
  value       = aws_lb.this.arn_suffix
}

output "alb_dns_name" {
  description = "DNS public de l'ALB"
  value       = aws_lb.this.dns_name
}

output "target_group_arn" {
  description = "ARN du Target Group frontend"
  value       = aws_lb_target_group.frontend.arn
}

output "target_group_frontend_arn" {
  description = "ARN du Target Group frontend"
  value       = aws_lb_target_group.frontend.arn
}

output "target_group_frontend_arn_suffix" {
  description = "ARN suffix du Target Group frontend (utilisé par CloudWatch)"
  value       = aws_lb_target_group.frontend.arn_suffix
}

output "target_group_backend_arn" {
  description = "ARN du Target Group backend"
  value       = aws_lb_target_group.backend.arn
}

output "target_group_backend_arn_suffix" {
  description = "ARN suffix du Target Group backend (utilisé par CloudWatch)"
  value       = aws_lb_target_group.backend.arn_suffix
}
