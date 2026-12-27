output "migratex_ecr_repository_url" {
  description = "ECR repository URL"
  value       = aws_ecr_repository.shop.repository_url
}

output "migratex_vpc_id" {
  description = "VPC ID the service runs in"
  value       = var.vpc_id
}

output "migratex_subnet_ids" {
  description = "Subnet IDs the service runs in"
  value       = var.subnet_ids
}

output "migratex_ecs_cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.shop.name
}

output "migratex_ecs_service_name" {
  description = "ECS service name"
  value       = aws_ecs_service.shop.name
}

output "migratex_log_group_name" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.shop.name
}

output "migratex_schedule_names" {
  description = "EventBridge schedule names (empty: no cron replacements)"
  value       = []
}

output "migratex_baseline_url" {
  description = "URL reaching the existing EC2 target group"
  value       = "http://${data.aws_lb.shop_alb.dns_name}"
}

output "migratex_candidate_url" {
  description = "URL reaching only the new container target group"
  value       = "http://${data.aws_lb.shop_alb.dns_name}"
}

output "migratex_candidate_headers" {
  description = "Headers required to route to the candidate (new) target group"
  value       = { "X-MigrateX-Target" = "candidate" }
}

output "migratex_cutover_listener_rule_arn" {
  description = "ARN of the weighted listener rule used for cutover"
  value       = aws_lb_listener_rule.weighted.arn
}

output "migratex_source_target_group_arn" {
  description = "ARN of the original EC2 instance-type target group"
  value       = var.source_target_group_arn
}

output "migratex_target_group_arn" {
  description = "ARN of the new IP-type target group for Fargate tasks"
  value       = aws_lb_target_group.shop_ip.arn
}

output "migratex_alarm_names" {
  description = "All alarm names managed by this plan"
  value = [
    aws_cloudwatch_metric_alarm.ecs_cpu.alarm_name,
    aws_cloudwatch_metric_alarm.ecs_memory.alarm_name,
    aws_cloudwatch_metric_alarm.shop_tg_8000_shop_alb_5xx.alarm_name,
    aws_cloudwatch_metric_alarm.shop_tg_8000_shop_alb_p99_latency.alarm_name,
  ]
}
