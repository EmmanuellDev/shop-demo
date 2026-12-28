output "migratex_ecr_repository_url" {
  value = aws_ecr_repository.app.repository_url
}

output "migratex_vpc_id" {
  value = var.vpc_id
}

output "migratex_subnet_ids" {
  value = var.subnet_ids
}

output "migratex_ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "migratex_ecs_service_name" {
  value = aws_ecs_service.app.name
}

output "migratex_log_group_name" {
  value = aws_cloudwatch_log_group.app.name
}

output "migratex_schedule_names" {
  value = [
    aws_scheduler_schedule.price_check.name,
    aws_scheduler_schedule.stock_report.name
  ]
}

output "migratex_cron_jobs" {
  value = {
    "job-251e93685172" = aws_scheduler_schedule.price_check.name
    "job-7879989cc56b" = aws_scheduler_schedule.stock_report.name
  }
}

output "migratex_baseline_url" {
  value = "http://shop-alb-557151151.ap-south-1.elb.amazonaws.com"
}

output "migratex_candidate_url" {
  value = "http://shop-alb-557151151.ap-south-1.elb.amazonaws.com"
}

output "migratex_candidate_headers" {
  value = {
    "X-MigrateX-Target" = "candidate"
  }
}

output "migratex_cutover_listener_rule_arn" {
  value = aws_lb_listener_rule.weighted.arn
}

output "migratex_source_target_group_arn" {
  value = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:targetgroup/shop-tg-8000/ec184b33b73fc3af"
}

output "migratex_target_group_arn" {
  value = aws_lb_target_group.app.arn
}

output "migratex_alarm_names" {
  value = [
    aws_cloudwatch_metric_alarm.cpu_high.alarm_name,
    aws_cloudwatch_metric_alarm.memory_high.alarm_name,
    aws_cloudwatch_metric_alarm.error_rate.alarm_name,
    aws_cloudwatch_metric_alarm.p99_latency.alarm_name,
    aws_cloudwatch_metric_alarm.carried_shop_alb_5xx.alarm_name,
    aws_cloudwatch_metric_alarm.carried_shop_alb_p99_latency.alarm_name
  ]
}
