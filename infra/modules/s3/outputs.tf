output "app_bucket_id" {
  description = "ID du bucket S3 applicatif"
  value       = aws_s3_bucket.app.id
}

output "app_bucket_arn" {
  description = "ARN du bucket S3 applicatif"
  value       = aws_s3_bucket.app.arn
}

output "app_bucket_name" {
  description = "Nom du bucket S3 applicatif"
  value       = aws_s3_bucket.app.bucket
}

output "backup_bucket_id" {
  description = "ID du bucket S3 backup"
  value       = aws_s3_bucket.backup.id
}

output "backup_bucket_arn" {
  description = "ARN du bucket S3 backup"
  value       = aws_s3_bucket.backup.arn
}

output "backup_bucket_name" {
  description = "Nom du bucket S3 backup"
  value       = aws_s3_bucket.backup.bucket
}

output "s3_endpoint_id" {
  description = "ID du S3 Gateway Endpoint"
  value       = aws_vpc_endpoint.s3.id
}
