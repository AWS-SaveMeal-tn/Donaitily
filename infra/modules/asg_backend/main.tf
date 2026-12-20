terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-6.1-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_launch_template" "backend" {
  name_prefix   = "${var.name_prefix}-lt-backend-"
  image_id      = data.aws_ami.al2023.id
  instance_type = var.instance_type
  key_name      = var.key_name

  iam_instance_profile {
    name = var.instance_profile_name
  }

  network_interfaces {
    security_groups             = [var.backend_sg_id]
    associate_public_ip_address = false
  }

  metadata_options {
    http_tokens                 = "required"
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 1
  }

  user_data = base64encode(templatefile("${path.module}/user_data_backend.sh.tpl", {
    app_repo_url                = var.app_repo_url
    db_host                     = var.db_host
    db_name                     = var.db_name
    db_user                     = var.db_user
    ssm_db_password_param       = var.ssm_db_password_param
    ssm_secret_key_param        = var.ssm_secret_key_param
    s3_bucket                   = var.s3_bucket_name
    backup_bucket               = var.backup_bucket_name
    sns_app_topic_arn           = var.sns_app_topic_arn
    email_notifications_enabled = var.email_notifications_enabled
    smtp_host                   = var.smtp_host
    smtp_port                   = var.smtp_port
    smtp_username               = var.smtp_username
    smtp_from_email             = var.smtp_from_email
    smtp_use_tls                = var.smtp_use_tls
    smtp_use_ssl                = var.smtp_use_ssl
    ssm_smtp_password_param     = var.ssm_smtp_password_param
    alb_dns_name                = var.alb_dns_name
    aws_region                  = var.aws_region
    cw_log_group_app            = var.cw_log_group_app
    cw_log_group_system         = var.cw_log_group_system
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.name_prefix}-backend"
      Role = "backend"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "backend" {
  name                      = "${var.name_prefix}-asg-backend"
  vpc_zone_identifier       = var.backend_subnet_ids
  min_size                  = var.asg_min
  max_size                  = var.asg_max
  desired_capacity          = var.asg_desired
  health_check_type         = var.target_group_arn != null ? "ELB" : "EC2"
  health_check_grace_period = 180
  target_group_arns         = var.target_group_arn != null ? [var.target_group_arn] : []

  launch_template {
    id      = aws_launch_template.backend.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-backend"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}
