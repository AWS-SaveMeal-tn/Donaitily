variable "name_prefix" {
  description = "Préfixe de nommage"
  type        = string
}

variable "vpc_id" {
  description = "ID du VPC"
  type        = string
}

variable "aws_region" {
  description = "Région AWS"
  type        = string
  default     = "us-east-1"
}

variable "private_route_table_ids" {
  description = "IDs des route tables privées auxquelles associer le Gateway Endpoint S3"
  type        = list(string)
}
