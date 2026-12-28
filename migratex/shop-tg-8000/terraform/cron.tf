# ---- price_check job ----
resource "aws_ecs_task_definition" "price_check" {
  family                   = "migratex-shop-tg-8000-price-check"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name       = "app"
      image      = local.effective_image_uri
      essential  = true
      cpu        = 512
      memory     = 1024
      entryPoint = ["/bin/sh", "-c"]
      command    = ["/opt/shop-demo/scripts/price_check.sh"]

      portMappings = []

      environment = [
        { name = "SHOP_PORT", value = "8001" }
      ]

      secrets = []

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
          awslogs-group         = aws_cloudwatch_log_group.shop.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "price-check"
        }
      }
    }
  ])

  volume {
    name = "tmp"
  }

  tags = local.tags
}

resource "aws_scheduler_schedule" "price_check" {
  name                         = "migratex-shop-tg-8000-price-check"
  description                  = "migratex-job:job-251e93685172"
  schedule_expression          = "cron(0/15 * * * ? *)"
  schedule_expression_timezone = "UTC"
  state                        = "DISABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = aws_ecs_cluster.shop.arn
    role_arn = aws_iam_role.scheduler.arn

    ecs_parameters {
      task_definition_arn = aws_ecs_task_definition.price_check.arn
      launch_type         = "FARGATE"
      task_count          = 1

      network_configuration {
        assign_public_ip = true
        subnets          = var.subnet_ids
        security_groups  = [aws_security_group.tasks.id]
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

# ---- stock_report job ----
resource "aws_ecs_task_definition" "stock_report" {
  family                   = "migratex-shop-tg-8000-stock-report"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name       = "app"
      image      = local.effective_image_uri
      essential  = true
      cpu        = 512
      memory     = 1024
      entryPoint = ["/bin/sh", "-c"]
      command    = ["/opt/shop-demo/scripts/stock_report.sh"]

      portMappings = []

      environment = [
        { name = "SHOP_PORT", value = "8001" }
      ]

      secrets = []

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
          awslogs-group         = aws_cloudwatch_log_group.shop.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "stock-report"
        }
      }
    }
  ])

  volume {
    name = "tmp"
  }

  tags = local.tags
}

resource "aws_scheduler_schedule" "stock_report" {
  name                         = "migratex-shop-tg-8000-stock-report"
  description                  = "migratex-job:job-7879989cc56b"
  schedule_expression          = "cron(0/5 * * * ? *)"
  schedule_expression_timezone = "UTC"
  state                        = "DISABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = aws_ecs_cluster.shop.arn
    role_arn = aws_iam_role.scheduler.arn

    ecs_parameters {
      task_definition_arn = aws_ecs_task_definition.stock_report.arn
      launch_type         = "FARGATE"
      task_count          = 1

      network_configuration {
        assign_public_ip = true
        subnets          = var.subnet_ids
        security_groups  = [aws_security_group.tasks.id]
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
