terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ---------------------------------------------------------------------------
# Variables
# ---------------------------------------------------------------------------
variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "vpc_id" {
  type    = string
  default = "vpc-008fa0bd757e9871b"
}

variable "subnet_ids" {
  type    = list(string)
  default = ["subnet-025204e4f22c72ce1", "subnet-0d67eca128c352156"]
}

variable "image_uri" {
  type    = string
  default = "058744991958.dkr.ecr.ap-south-1.amazonaws.com/migratex-shop-tg-8000:latest"
}

variable "sidecar_image_uris" {
  type = map(string)
  default = {
    nginx = "nginx:1.30-alpine"
  }
}

variable "log_retention_days" {
  type    = number
  default = 3
}

# ---------------------------------------------------------------------------
# SNS topic for alerts (alert_email set)
# ---------------------------------------------------------------------------
resource "aws_sns_topic" "alerts" {
  name              = "migratex-shop-tg-8000-alerts"
  kms_master_key_id = "alias/aws/sns"

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_sns_topic_subscription" "alerts_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = "hubive.you@gmail.com"
}

locals {
  effective_alarm_actions = [aws_sns_topic.alerts.arn]
}

# ---------------------------------------------------------------------------
# ECR repository
# ---------------------------------------------------------------------------
resource "aws_ecr_repository" "app" {
  name                 = "migratex-shop-tg-8000"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# CloudWatch log group
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "app" {
  name              = "/migratex/shop-tg-8000"
  retention_in_days = var.log_retention_days

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# KMS key for EventBridge Scheduler schedules
# ---------------------------------------------------------------------------
data "aws_caller_identity" "current" {}

resource "aws_kms_key" "scheduler" {
  description             = "CMK for migratex-shop-tg-8000 EventBridge Scheduler schedules"
  enable_key_rotation     = true
  deletion_window_in_days = 7

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowSchedulerUse"
        Effect = "Allow"
        Principal = {
          Service = "scheduler.amazonaws.com"
        }
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_kms_alias" "scheduler" {
  name          = "alias/migratex-shop-tg-8000-scheduler"
  target_key_id = aws_kms_key.scheduler.key_id
}

# ---------------------------------------------------------------------------
# ECS cluster
# ---------------------------------------------------------------------------
resource "aws_ecs_cluster" "main" {
  name = "migratex-shop-tg-8000"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name       = aws_ecs_cluster.main.name
  capacity_providers = ["FARGATE"]
}

# ---------------------------------------------------------------------------
# Task security group
# ---------------------------------------------------------------------------
resource "aws_security_group" "task" {
  name        = "migratex-shop-tg-8000-task"
  description = "ECS task security group for shop-tg-8000"
  vpc_id      = var.vpc_id

  ingress {
    description     = "ALB to nginx"
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = ["sg-0c2506d95c72fc633"]
  }

  egress {
    description = "HTTPS to internet for AWS APIs and ECR"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# IAM: ECS task execution role
# ---------------------------------------------------------------------------
resource "aws_iam_role" "execution" {
  name = "migratex-shop-tg-8000-exec"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_iam_role_policy_attachment" "execution_ecr" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# ---------------------------------------------------------------------------
# IAM: ECS task role
# ---------------------------------------------------------------------------
resource "aws_iam_role" "task" {
  name = "migratex-shop-tg-8000-task"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_iam_role_policy" "task_logs" {
  name = "migratex-shop-tg-8000-task-logs"
  role = aws_iam_role.task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ]
      Resource = "${aws_cloudwatch_log_group.app.arn}:*"
    }]
  })
}

# ---------------------------------------------------------------------------
# Target group (IP-type, new)
# ---------------------------------------------------------------------------
resource "aws_lb_target_group" "app" {
  name        = "migratex-shop-tg-8000-ip"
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

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# Listener rules: header rule (priority 1) + weighted rule (priority 2)
# ---------------------------------------------------------------------------
data "aws_lb" "existing" {
  arn = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:loadbalancer/app/shop-alb/5711ff31b95a3190"
}

data "aws_lb_listener" "existing" {
  arn = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:listener/app/shop-alb/5711ff31b95a3190/25052241b31f37a0"
}

resource "aws_lb_listener_rule" "candidate_header" {
  listener_arn = data.aws_lb_listener.existing.arn
  priority     = 1

  condition {
    http_header {
      http_header_name = "X-MigrateX-Target"
      values           = ["candidate"]
    }
  }

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_lb_listener_rule" "weighted" {
  listener_arn = data.aws_lb_listener.existing.arn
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
        arn    = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:targetgroup/shop-tg-8000/ec184b33b73fc3af"
        weight = 100
      }
      target_group {
        arn    = aws_lb_target_group.app.arn
        weight = 0
      }
    }
  }

  lifecycle {
    ignore_changes = [action]
  }

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# ECS task definition (service)
# ---------------------------------------------------------------------------
resource "aws_ecs_task_definition" "app" {
  family                   = "migratex-shop-tg-8000"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 512
  memory                   = 1024
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name      = "app"
      image     = var.image_uri
      essential = true
      cpu       = 410
      memory    = 768

      portMappings = []

      environment = [
        { name = "SHOP_PORT", value = "8001" }
      ]

      secrets = []

      stopTimeout = 60

      readonlyRootFilesystem = true

      mountPoints = [
        {
          sourceVolume  = "tmp"
          containerPath = "/tmp"
          readOnly      = false
        }
      ]

      healthCheck = {
        command     = ["CMD-SHELL", "python -c \"import urllib.request as u; u.urlopen('http://localhost:8001/health', timeout=3)\""]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 30
      }

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.app.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "app"
        }
      }
    },
    {
      name      = "nginx"
      image     = var.sidecar_image_uris["nginx"]
      essential = true
      cpu       = 102
      memory    = 256

      portMappings = [
        { containerPort = 8000, protocol = "tcp" },
        { containerPort = 80, protocol = "tcp" }
      ]

      readonlyRootFilesystem = true

      mountPoints = [
        {
          sourceVolume  = "nginx-cache"
          containerPath = "/var/cache/nginx"
          readOnly      = false
        },
        {
          sourceVolume  = "nginx-run"
          containerPath = "/var/run"
          readOnly      = false
        },
        {
          sourceVolume  = "nginx-tmp"
          containerPath = "/tmp"
          readOnly      = false
        }
      ]

      healthCheck = {
        command     = ["CMD-SHELL", "wget -q -O /dev/null http://127.0.0.1:8000/nginx-health"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 10
      }

      environment = []
      secrets     = []

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.app.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "nginx"
        }
      }
    }
  ])

  volume {
    name = "tmp"
  }

  volume {
    name = "nginx-cache"
  }

  volume {
    name = "nginx-run"
  }

  volume {
    name = "nginx-tmp"
  }

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# ECS service
# ---------------------------------------------------------------------------
resource "aws_ecs_service" "app" {
  name            = "migratex-shop-tg-8000"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = 2
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [aws_security_group.task.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.app.arn
    container_name   = "nginx"
    container_port   = 8000
  }

  health_check_grace_period_seconds = 30

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  depends_on = [
    aws_lb_listener_rule.weighted
  ]

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# Application Auto Scaling
# ---------------------------------------------------------------------------
resource "aws_appautoscaling_target" "app" {
  max_capacity       = 4
  min_capacity       = 2
  resource_id        = "service/${aws_ecs_cluster.main.name}/${aws_ecs_service.app.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

resource "aws_appautoscaling_policy" "cpu" {
  name               = "migratex-shop-tg-8000-cpu"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.app.resource_id
  scalable_dimension = aws_appautoscaling_target.app.scalable_dimension
  service_namespace  = aws_appautoscaling_target.app.service_namespace

  target_tracking_scaling_policy_configuration {
    target_value = 60.0

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
  }
}

# ---------------------------------------------------------------------------
# CloudWatch alarms
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "migratex-shop-tg-8000-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = 85.0
  alarm_description   = "ECS service CPU utilization above 85%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.main.name
    ServiceName = aws_ecs_service.app.name
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_cloudwatch_metric_alarm" "memory_high" {
  alarm_name          = "migratex-shop-tg-8000-memory-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = 90.0
  alarm_description   = "ECS service memory utilization above 90%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.main.name
    ServiceName = aws_ecs_service.app.name
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_cloudwatch_metric_alarm" "error_rate" {
  alarm_name          = "migratex-shop-tg-8000-error-rate"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 10.0
  alarm_description   = "New target group 5xx error count above threshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    TargetGroup  = aws_lb_target_group.app.arn_suffix
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_cloudwatch_metric_alarm" "p99_latency" {
  alarm_name          = "migratex-shop-tg-8000-p99-latency"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  extended_statistic  = "p99"
  threshold           = 1.5
  alarm_description   = "New target group p99 latency above 1500ms"
  treat_missing_data  = "notBreaching"

  dimensions = {
    TargetGroup  = aws_lb_target_group.app.arn_suffix
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# Carried alarms
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "carried_shop_alb_5xx" {
  alarm_name          = "shop-tg-8000-shop-alb-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 10.0
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_cloudwatch_metric_alarm" "carried_shop_alb_p99_latency" {
  alarm_name          = "shop-tg-8000-shop-alb-p99-latency"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  extended_statistic  = "p99"
  threshold           = 1.5
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

# ---------------------------------------------------------------------------
# EventBridge Scheduler IAM role (shared by both cron jobs)
# ---------------------------------------------------------------------------
resource "aws_iam_role" "scheduler" {
  name = "migratex-shop-tg-8000-scheduler"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_iam_role_policy" "scheduler" {
  name = "migratex-shop-tg-8000-scheduler"
  role = aws_iam_role.scheduler.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["ecs:RunTask"]
        Resource = [
          "arn:aws:ecs:ap-south-1:058744991958:task-definition/migratex-shop-tg-8000-price-check",
          "arn:aws:ecs:ap-south-1:058744991958:task-definition/migratex-shop-tg-8000-price-check:*",
          "arn:aws:ecs:ap-south-1:058744991958:task-definition/migratex-shop-tg-8000-stock-report",
          "arn:aws:ecs:ap-south-1:058744991958:task-definition/migratex-shop-tg-8000-stock-report:*"
        ]
      },
      {
        Effect = "Allow"
        Action = ["iam:PassRole"]
        Resource = [
          aws_iam_role.execution.arn,
          aws_iam_role.task.arn
        ]
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Cron job 1: price_check (job-251e93685172)
# ---------------------------------------------------------------------------
resource "aws_ecs_task_definition" "price_check" {
  family                   = "migratex-shop-tg-8000-price-check"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 512
  memory                   = 1024
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  volume {
    name = "tmp"
  }

  container_definitions = jsonencode([
    {
      name       = "app"
      image      = var.image_uri
      essential  = true
      cpu        = 512
      memory     = 1024
      entryPoint = ["/bin/sh", "-c"]
      command    = ["/opt/shop-demo/scripts/price_check.sh"]

      environment = [
        { name = "SHOP_PORT", value = "8001" }
      ]

      secrets = []

      portMappings = []

      readonlyRootFilesystem = true

      mountPoints = [
        {
          sourceVolume  = "tmp"
          containerPath = "/tmp"
          readOnly      = false
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.app.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "price-check"
        }
      }
    }
  ])

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_scheduler_schedule" "price_check" {
  name                         = "migratex-shop-tg-8000-price-check"
  description                  = "migratex-job:job-251e93685172"
  schedule_expression          = "cron(0/15 * * * ? *)"
  schedule_expression_timezone = "UTC"
  state                        = "DISABLED"
  kms_key_arn                  = aws_kms_key.scheduler.arn

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = aws_ecs_cluster.main.arn
    role_arn = aws_iam_role.scheduler.arn

    ecs_parameters {
      task_definition_arn = aws_ecs_task_definition.price_check.arn
      launch_type         = "FARGATE"
      task_count          = 1

      network_configuration {
        subnets          = var.subnet_ids
        security_groups  = [aws_security_group.task.id]
        assign_public_ip = true
      }
    }

    retry_policy {
      maximum_retry_attempts = 0
    }
  }

  lifecycle {
    ignore_changes = [state]
  }
}

# ---------------------------------------------------------------------------
# Cron job 2: stock_report (job-7879989cc56b)
# ---------------------------------------------------------------------------
resource "aws_ecs_task_definition" "stock_report" {
  family                   = "migratex-shop-tg-8000-stock-report"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 512
  memory                   = 1024
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  volume {
    name = "tmp"
  }

  container_definitions = jsonencode([
    {
      name       = "app"
      image      = var.image_uri
      essential  = true
      cpu        = 512
      memory     = 1024
      entryPoint = ["/bin/sh", "-c"]
      command    = ["/opt/shop-demo/scripts/stock_report.sh"]

      environment = [
        { name = "SHOP_PORT", value = "8001" }
      ]

      secrets = []

      portMappings = []

      readonlyRootFilesystem = true

      mountPoints = [
        {
          sourceVolume  = "tmp"
          containerPath = "/tmp"
          readOnly      = false
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.app.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "stock-report"
        }
      }
    }
  ])

  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}

resource "aws_scheduler_schedule" "stock_report" {
  name                         = "migratex-shop-tg-8000-stock-report"
  description                  = "migratex-job:job-7879989cc56b"
  schedule_expression          = "cron(0/5 * * * ? *)"
  schedule_expression_timezone = "UTC"
  state                        = "DISABLED"
  kms_key_arn                  = aws_kms_key.scheduler.arn

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = aws_ecs_cluster.main.arn
    role_arn = aws_iam_role.scheduler.arn

    ecs_parameters {
      task_definition_arn = aws_ecs_task_definition.stock_report.arn
      launch_type         = "FARGATE"
      task_count          = 1

      network_configuration {
        subnets          = var.subnet_ids
        security_groups  = [aws_security_group.task.id]
        assign_public_ip = true
      }
    }

    retry_policy {
      maximum_retry_attempts = 0
    }
  }

  lifecycle {
    ignore_changes = [state]
  }
}
