locals {
  effective_image_uri = var.image_uri != "" ? var.image_uri : "${aws_ecr_repository.shop.repository_url}:latest"
}

resource "aws_ecs_task_definition" "shop" {
  family                   = "migratex-shop-tg-8000"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name      = "app"
      image     = local.effective_image_uri
      essential = true
      cpu       = 410
      memory    = 768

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

      healthCheck = {
        command     = ["CMD-SHELL", "python -c \"import urllib.request as u; u.urlopen('http://localhost:8001/health', timeout=3)\""]
        interval    = 30
        timeout     = 5
        startPeriod = 30
        retries     = 3
      }

      stopTimeout = 60

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.shop.name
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
        {
          containerPort = 8000
          protocol      = "tcp"
        }
      ]

      environment = []
      secrets     = []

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
        startPeriod = 15
        retries     = 3
      }

      stopTimeout = 60

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.shop.name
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

  tags = local.tags
}
