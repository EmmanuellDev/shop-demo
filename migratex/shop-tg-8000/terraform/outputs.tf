output "migratex_ecr_repository_url" {
  description = "ECR repository URL for the shop image."
  value       = aws_ecr_repository.shop.repository_url
}

output "migratex_vpc_id" {
  description = "VPC ID the service runs in."
  value       = var.vpc_id
}

output "migratex_subnet_ids" {
  description = "Subnet IDs the service runs in."
  value       = var.subnet_ids
}

output "migratex_ecs_cluster_name" {
  description = "ECS cluster name."
  value       = aws_ecs_cluster.shop.name
}

output "migratex_ecs_service_name" {
  description = "ECS service name."
  value       = aws_ecs_service.shop.name
}

output "migratex_log_group_name" {
  description = "CloudWatch log group name."
  value       = aws_cloudwatch_log_group.shop.name
}

output "migratex_schedule_names" {
  description = "List of EventBridge Scheduler schedule names."
  value = [
    aws_scheduler_schedule.price_check.name,
    aws_scheduler_schedule.stock_report.name
  ]
}

output "migratex_cron_jobs" {
  description = "Map of job_id to EventBridge schedule name."
  value = {
    "job-251e93685172" = aws_scheduler_schedule.price_check.name
    "job-7879989cc56b" = aws_scheduler_schedule.stock_report.name
  }
}

output "migratex_baseline_url" {
  description = "URL reaching the existing EC2 target group (baseline)."
  value       = "http://shop-alb-557151151.ap-south-1.elb.amazonaws.com"
}

output "migratex_candidate_url" {
  description = "URL reaching only the new Fargate target group (via header)."
  value       = "http://shop-alb-557151151.ap-south-1.elb.amazonaws.com"
}

output "migratex_candidate_headers" {
  description = "Header map to route requests to the candidate target group."
  value       = { "X-MigrateX-Target" = "candidate" }
}

output "migratex_cutover_listener_rule_arn" {
  description = "ARN of the weighted listener rule for cutover traffic shifting."
  value       = aws_lb_listener_rule.weighted.arn
}

output "migratex_source_target_group_arn" {
  description = "ARN of the existing EC2 instance-type target group."
  value       = var.source_target_group_arn
}

output "migratex_target_group_arn" {
  description = "ARN of the new Fargate IP-type target group."
  value       = aws_lb_target_group.shop_fargate.arn
}

output "migratex_alarm_names" {
  description = "All alarm names created by this module."
  value = [
    aws_cloudwatch_metric_alarm.cpu_high.alarm_name,
    aws_cloudwatch_metric_alarm.memory_high.alarm_name,
    aws_cloudwatch_metric_alarm.error_rate.alarm_name,
    aws_cloudwatch_metric_alarm.p99_latency.alarm_name,
    aws_cloudwatch_metric_alarm.shop_alb_5xx.alarm_name,
    aws_cloudwatch_metric_alarm.shop_alb_p99_latency.alarm_name
  ]
}
