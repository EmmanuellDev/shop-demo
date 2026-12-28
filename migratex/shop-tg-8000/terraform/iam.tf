# ---- ECS Task Execution Role ----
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

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "execution_managed" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# ---- ECS Task Role ----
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

  tags = local.tags
}

# Minimal task role: no SSM, no wildcard actions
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
      Resource = "${aws_cloudwatch_log_group.shop.arn}:*"
    }]
  })
}

# ---- EventBridge Scheduler Role ----
resource "aws_iam_role" "scheduler" {
  name = "migratex-shop-tg-8000-sched"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = local.tags
}

resource "aws_iam_role_policy" "scheduler_policy" {
  name = "migratex-shop-tg-8000-sched-pol"
  role = aws_iam_role.scheduler.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["ecs:RunTask"]
        Resource = [
          aws_ecs_task_definition.price_check.arn,
          "${aws_ecs_task_definition.price_check.arn_without_revision}:*",
          aws_ecs_task_definition.stock_report.arn,
          "${aws_ecs_task_definition.stock_report.arn_without_revision}:*"
        ]
        Condition = {
          ArnLike = {
            "ecs:cluster" = aws_ecs_cluster.shop.arn
          }
        }
      },
      {
        Effect = "Allow"
        Action = ["iam:PassRole"]
        Resource = [
          aws_iam_role.task.arn,
          aws_iam_role.execution.arn
        ]
      }
    ]
  })
}
