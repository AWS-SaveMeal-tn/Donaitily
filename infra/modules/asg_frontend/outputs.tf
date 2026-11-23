output "asg_name" {
  description = "Nom de l'Auto Scaling Group frontend"
  value       = aws_autoscaling_group.frontend.name
}

output "launch_template_id" {
  description = "ID du Launch Template frontend"
  value       = aws_launch_template.frontend.id
}
