resource "aws_sns_topic" "alerts" {
  name = "migratex-shop-tg-8000-alerts"

  tags = local.tags
}

resource "aws_sns_topic_subscription" "alerts_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

locals {
  effective_alarm_actions = length(var.alarm_actions) > 0 ? var.alarm_actions : [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "migratex-shop-tg-8000-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = 85.0
  alarm_description   = "ECS service CPU utilisation above 85%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.shop.name
    ServiceName = aws_ecs_service.shop.name
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = local.tags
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
  alarm_description   = "ECS service memory utilisation above 90%"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.shop.name
    ServiceName = aws_ecs_service.shop.name
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = local.tags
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
    TargetGroup  = aws_lb_target_group.shop_fargate.arn_suffix
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = local.tags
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
    TargetGroup  = aws_lb_target_group.shop_fargate.arn_suffix
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = local.tags
}

# Carried alarms (recreated, now notifying the SNS topic)
resource "aws_cloudwatch_metric_alarm" "shop_alb_5xx" {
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
    TargetGroup  = aws_lb_target_group.shop_fargate.arn_suffix
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = local.tags
}

resource "aws_cloudwatch_metric_alarm" "shop_alb_p99_latency" {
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
    TargetGroup  = aws_lb_target_group.shop_fargate.arn_suffix
    LoadBalancer = data.aws_lb.existing.arn_suffix
  }

  alarm_actions = local.effective_alarm_actions
  ok_actions    = local.effective_alarm_actions

  tags = local.tags
}

data "aws_lb" "existing" {
  arn = var.load_balancer_arn
}
