output "alb_id" {
  description = "ID de l'Application Load Balancer"
  value       = aws_lb.this.id
}

output "alb_arn" {
  description = "ARN de l'Application Load Balancer"
  value       = aws_lb.this.arn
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

output "target_group_backend_arn" {
  description = "ARN du Target Group backend"
  value       = aws_lb_target_group.backend.arn
}
