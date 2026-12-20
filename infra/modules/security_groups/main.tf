terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

# ALB : HTTP public entrant uniquement, sortie limitée aux ports applicatifs du VPC.
resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-sg-alb"
  description = "ALB: HTTP public inbound, restricted VPC outbound"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP public depuis Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Forward HTTP vers Frontend (VPC)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Forward API vers Backend (VPC)"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = {
    Name = "${var.name_prefix}-sg-alb"
  }
}

# Frontend : HTTP uniquement depuis l'ALB (ouverture L3 VPC supprimée).
resource "aws_security_group" "frontend" {
  name        = "${var.name_prefix}-sg-frontend"
  description = "Frontend: HTTP from ALB only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTP only from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "HTTP outbound to ALB public IP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTPS outbound (SSM, CloudWatch, dnf, pip, git)"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name_prefix}-sg-frontend"
  }
}

# Backend : API 8080 uniquement depuis l'ALB, sortie vers RDS (5432) et HTTPS (443).
resource "aws_security_group" "backend" {
  name        = "${var.name_prefix}-sg-backend"
  description = "Backend prive: API 8080 from ALB only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "API 8080 only from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "PostgreSQL to RDS (VPC)"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "HTTPS outbound (SSM, S3, CloudWatch, dnf, pip, git)"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  dynamic "egress" {
    for_each = var.email_notifications_enabled ? { smtp = var.smtp_port } : {}

    content {
      description = "SMTP outbound for email notifications"
      from_port   = egress.value
      to_port     = egress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  tags = {
    Name = "${var.name_prefix}-sg-backend"
  }
}

# DB : PostgreSQL 5432 uniquement depuis le Backend, aucune sortie initiée par RDS.
resource "aws_security_group" "db" {
  name        = "${var.name_prefix}-sg-db"
  description = "RDS: PostgreSQL 5432 only from backend"
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL only from Backend"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  tags = {
    Name = "${var.name_prefix}-sg-db"
  }
}
