terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  workload  = "shop-tg-8000"
  plan_hash = "c078bf786f21dceaae7bb6a522dc54f2e5a694cfc40086d882b64fab7f72fa23"
  common_tags = {
    "migratex:workload"  = local.workload
    "migratex:plan-hash" = local.plan_hash
  }
}

# -----------------------------------------------------------------------
# SNS topic for alerts
# -----------------------------------------------------------------------
resource "aws_sns_topic" "alerts" {
  name              = "${local.workload}-alerts"
  kms_master_key_id = "alias/aws/sns"
  tags              = local.common_tags
}

resource "aws_sns_topic_subscription" "alerts_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# -----------------------------------------------------------------------
# ECR repository
# -----------------------------------------------------------------------
resource "aws_ecr_repository" "shop" {
  name                 = local.workload
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = local.common_tags
}

# -----------------------------------------------------------------------
# CloudWatch log group
# -----------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "shop" {
  name              = "/ecs/${local.workload}"
  retention_in_days = var.log_retention_days
  tags              = local.common_tags
}

# -----------------------------------------------------------------------
# IAM: ECS task execution role
# -----------------------------------------------------------------------
data "aws_iam_policy_document" "ecs_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "execution" {
  name               = "${local.workload}-execution"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
  tags               = local.common_tags
}

resource "aws_iam_role_policy_attachment" "execution_managed" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# -----------------------------------------------------------------------
# IAM: ECS task role (least-privilege)
# -----------------------------------------------------------------------
resource "aws_iam_role" "task" {
  name               = "${local.workload}-task"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
  tags               = local.common_tags
}

data "aws_iam_policy_document" "task_policy" {
  statement {
    sid    = "CloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.shop.arn}:*"]
  }
}

resource "aws_iam_role_policy" "task_inline" {
  name   = "${local.workload}-task-policy"
  role   = aws_iam_role.task.id
  policy = data.aws_iam_policy_document.task_policy.json
}

# -----------------------------------------------------------------------
# Security group for ECS tasks
# -----------------------------------------------------------------------
resource "aws_security_group" "tasks" {
  name        = "${local.workload}-tasks"
  description = "ECS tasks for ${local.workload}"
  vpc_id      = var.vpc_id

  ingress {
    description     = "App port from ALB"
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [var.alb_security_group_id]
  }

  egress {
    description = "HTTPS to AWS APIs and ECR"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${local.workload}-tasks" })
}

# -----------------------------------------------------------------------
# VPC endpoints (missing_endpoints: ecr.api, ecr.dkr, logs, s3, sts)
# -----------------------------------------------------------------------
resource "aws_security_group" "vpc_endpoints" {
  name        = "${local.workload}-vpc-endpoints"
  description = "VPC interface endpoints for ${local.workload}"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTPS from task security group"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.tasks.id]
  }

  egress {
    description = "HTTPS outbound"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "${local.workload}-vpc-endpoints" })
}

resource "aws_vpc_endpoint" "ecr_api" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.api"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
  tags                = merge(local.common_tags, { Name = "${local.workload}-ecr-api" })
}

resource "aws_vpc_endpoint" "ecr_dkr" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
  tags                = merge(local.common_tags, { Name = "${local.workload}-ecr-dkr" })
}

resource "aws_vpc_endpoint" "logs" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.logs"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
  tags                = merge(local.common_tags, { Name = "${local.workload}-logs" })
}

resource "aws_vpc_endpoint" "sts" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.sts"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
  tags                = merge(local.common_tags, { Name = "${local.workload}-sts" })
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = var.route_table_ids
  tags              = merge(local.common_tags, { Name = "${local.workload}-s3" })
}

# -----------------------------------------------------------------------
# ECS cluster
# -----------------------------------------------------------------------
resource "aws_ecs_cluster" "shop" {
  name = local.workload

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = local.common_tags
}

resource "aws_ecs_cluster_capacity_providers" "shop" {
  cluster_name       = aws_ecs_cluster.shop.name
  capacity_providers = ["FARGATE"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

# -----------------------------------------------------------------------
# ECS task definition
# -----------------------------------------------------------------------
resource "aws_ecs_task_definition" "shop" {
  family                   = local.workload
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name      = local.workload
      image     = var.image_uri
      essential = true

      portMappings = [
        {
          containerPort = 8000
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "SHOP_PORT"
          value = "8000"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.shop.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "python -c \"import urllib.request as u; u.urlopen('http://localhost:8000/health', timeout=3)\""]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 30
      }

      stopTimeout = 35
    }
  ])

  tags = local.common_tags
}

# -----------------------------------------------------------------------
# New IP-type target group for Fargate tasks
# -----------------------------------------------------------------------
resource "aws_lb_target_group" "shop_ip" {
  name        = "${local.workload}-ip"
  port        = 8000
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  deregistration_delay = 30

  health_check {
    enabled             = true
    path                = "/health"
    protocol            = "HTTP"
    port                = "traffic-port"
    matcher             = "200"
    healthy_threshold   = 5
    unhealthy_threshold = 2
    interval            = 30
    timeout             = 5
  }

  tags = local.common_tags
}

# -----------------------------------------------------------------------
# ECS service
# -----------------------------------------------------------------------
resource "aws_ecs_service" "shop" {
  name            = local.workload
  cluster         = aws_ecs_cluster.shop.id
  task_definition = aws_ecs_task_definition.shop.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [aws_security_group.tasks.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.shop_ip.arn
    container_name   = local.workload
    container_port   = 8000
  }

  health_check_grace_period_seconds = 30

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  lifecycle {
    ignore_changes = [desired_count]
  }

  tags = local.common_tags

  depends_on = [
    aws_iam_role_policy_attachment.execution_managed,
    aws_lb_listener_rule.weighted,
  ]
}

# -----------------------------------------------------------------------
# ALB listener rules: header-based candidate rule (priority 1)
# and weighted cutover rule (priority 2, starts at weight 0)
# -----------------------------------------------------------------------
data "aws_lb" "shop_alb" {
  arn = var.load_balancer_arn
}

resource "aws_lb_listener_rule" "candidate_header" {
  listener_arn = var.listener_arn
  priority     = 1

  condition {
    http_header {
      http_header_name = "X-MigrateX-Target"
      values           = ["candidate"]
    }
  }

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.shop_ip.arn
  }

  tags = local.common_tags
}

resource "aws_lb_listener_rule" "weighted" {
  listener_arn = var.listener_arn
  priority     = 2

  condition {
    path_pattern {
      values = ["/*"]
    }
  }

  action {
    type = "forward"
    forward {
      target_group {
        arn    = var.source_target_group_arn
        weight = 100
      }
      target_group {
        arn    = aws_lb_target_group.shop_ip.arn
        weight = 0
      }
    }
  }

  lifecycle {
    ignore_changes = [action]
  }

  tags = local.common_tags
}

# -----------------------------------------------------------------------
# Application Auto Scaling
# -----------------------------------------------------------------------
resource "aws_appautoscaling_target" "shop" {
  max_capacity       = var.max_count
  min_capacity       = var.min_count
  resource_id        = "service/${aws_ecs_cluster.shop.name}/${aws_ecs_service.shop.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

resource "aws_appautoscaling_policy" "cpu" {
  name               = "${local.workload}-cpu-tracking"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.shop.resource_id
  scalable_dimension = aws_appautoscaling_target.shop.scalable_dimension
  service_namespace  = aws_appautoscaling_target.shop.service_namespace

  target_tracking_scaling_policy_configuration {
    target_value       = var.cpu_target_value
    scale_in_cooldown  = 300
    scale_out_cooldown = 60

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
  }
}

# -----------------------------------------------------------------------
# CloudWatch alarms
# -----------------------------------------------------------------------

# ECS CPU alarm
resource "aws_cloudwatch_metric_alarm" "ecs_cpu" {
  alarm_name          = "${local.workload}-ecs-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = var.max_cpu_pct
  alarm_description   = "ECS CPU utilization exceeded ${var.max_cpu_pct}%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.shop.name
    ServiceName = aws_ecs_service.shop.name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = local.common_tags
}

# ECS Memory alarm
resource "aws_cloudwatch_metric_alarm" "ecs_memory" {
  alarm_name          = "${local.workload}-ecs-memory"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = var.max_memory_pct
  alarm_description   = "ECS memory utilization exceeded ${var.max_memory_pct}%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.shop.name
    ServiceName = aws_ecs_service.shop.name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = local.common_tags
}

# Carried alarm: shop-alb-5xx
resource "aws_cloudwatch_metric_alarm" "shop_tg_8000_shop_alb_5xx" {
  alarm_name          = "${local.workload}-shop-alb-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 10.0
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = data.aws_lb.shop_alb.arn_suffix
    TargetGroup  = aws_lb_target_group.shop_ip.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = local.common_tags
}

# Carried alarm: shop-alb-p99-latency
resource "aws_cloudwatch_metric_alarm" "shop_tg_8000_shop_alb_p99_latency" {
  alarm_name          = "${local.workload}-shop-alb-p99-latency"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  extended_statistic  = "p99"
  threshold           = 1.5
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = data.aws_lb.shop_alb.arn_suffix
    TargetGroup  = aws_lb_target_group.shop_ip.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = local.common_tags
}
