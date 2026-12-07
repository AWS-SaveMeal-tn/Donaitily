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

resource "aws_launch_template" "frontend" {
  name_prefix   = "${var.name_prefix}-lt-frontend-"
  image_id      = data.aws_ami.al2023.id
  instance_type = var.instance_type
  key_name      = var.key_name

  iam_instance_profile {
    name = var.instance_profile_name
  }

  network_interfaces {
    security_groups             = [var.frontend_sg_id]
    associate_public_ip_address = true
  }

  metadata_options {
    http_tokens                 = "required"
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 1
  }

  user_data = base64encode(templatefile("${path.module}/user_data_frontend.sh.tpl", {
    app_repo_url         = var.app_repo_url
    backend_api_url      = var.backend_api_url
    alb_dns_name         = var.alb_dns_name
    aws_region           = var.aws_region
    ssm_secret_key_param = var.ssm_secret_key_param
    cw_log_group_nginx   = var.cw_log_group_nginx
    cw_log_group_app     = var.cw_log_group_app
    cw_log_group_system  = var.cw_log_group_system
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.name_prefix}-frontend"
      Role = "frontend"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "frontend" {
  name                      = "${var.name_prefix}-asg-frontend"
  vpc_zone_identifier       = var.frontend_subnet_ids
  min_size                  = var.asg_min
  max_size                  = var.asg_max
  desired_capacity          = var.asg_desired
  health_check_type         = "ELB"
  health_check_grace_period = 120
  target_group_arns         = [var.target_group_arn]

  launch_template {
    id      = aws_launch_template.frontend.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-frontend"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}
