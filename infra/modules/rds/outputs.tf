output "db_instance_id" {
  description = "ID (identifier) de l'instance RDS"
  value       = aws_db_instance.this.identifier
}

output "db_endpoint" {
  description = "Endpoint RDS (host:port)"
  value       = aws_db_instance.this.endpoint
}

output "db_address" {
  description = "Adresse RDS (host uniquement)"
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "Port RDS"
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Nom de la base de données"
  value       = aws_db_instance.this.db_name
}
