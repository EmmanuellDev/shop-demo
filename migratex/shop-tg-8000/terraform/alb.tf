resource "aws_lb_target_group" "shop_fargate" {
  name        = "migratex-shop-tg-8000-ip"
  port        = 8000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    path                = "/health"
    protocol            = "HTTP"
    port                = "traffic-port"
    healthy_threshold   = 5
    unhealthy_threshold = 2
    interval            = 30
    timeout             = 5
    matcher             = "200"
  }

  deregistration_delay = 30

  tags = local.tags
}

# Listener rule priority 1: header-based rule to route X-MigrateX-Target: candidate to new TG
resource "aws_lb_listener_rule" "candidate_header" {
  listener_arn = var.listener_arn
  priority     = 1

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.shop_fargate.arn
  }

  condition {
    http_header {
      http_header_name = "X-MigrateX-Target"
      values           = ["candidate"]
    }
  }

  tags = local.tags
}

# Listener rule priority 2: weighted rule (new TG at weight 0, EC2 TG at weight 100)
resource "aws_lb_listener_rule" "weighted" {
  listener_arn = var.listener_arn
  priority     = 2

  action {
    type = "forward"
    forward {
      target_group {
        arn    = var.source_target_group_arn
        weight = 100
      }
      target_group {
        arn    = aws_lb_target_group.shop_fargate.arn
        weight = 0
      }
      stickiness {
        enabled  = false
        duration = 1
      }
    }
  }

  condition {
    path_pattern {
      values = ["/*"]
    }
  }

  lifecycle {
    ignore_changes = [action]
  }

  tags = local.tags
}
