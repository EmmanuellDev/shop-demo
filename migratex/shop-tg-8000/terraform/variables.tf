variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "vpc_id" {
  description = "VPC ID for the workload"
  type        = string
  default     = "vpc-008fa0bd757e9871b"
}

variable "subnet_ids" {
  description = "Subnet IDs for ECS tasks"
  type        = list(string)
  default     = ["subnet-025204e4f22c72ce1", "subnet-0d67eca128c352156"]
}

variable "route_table_ids" {
  description = "Route table IDs for the S3 Gateway endpoint"
  type        = list(string)
  default     = ["rtb-0b604b5f0d7dfb5cf"]
}

variable "alb_security_group_id" {
  description = "Security group ID of the ALB"
  type        = string
  default     = "sg-0c2506d95c72fc633"
}

variable "load_balancer_arn" {
  description = "ARN of the existing ALB"
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:loadbalancer/app/shop-alb/5711ff31b95a3190"
}

variable "listener_arn" {
  description = "ARN of the existing ALB listener"
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:listener/app/shop-alb/5711ff31b95a3190/25052241b31f37a0"
}

variable "source_target_group_arn" {
  description = "ARN of the existing EC2 instance-type target group"
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:targetgroup/shop-tg-8000/ec184b33b73fc3af"
}

variable "image_uri" {
  description = "Container image URI for the ECS task"
  type        = string
  default     = ""
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 3
}

variable "desired_count" {
  description = "Desired ECS task count"
  type        = number
  default     = 2
}

variable "min_count" {
  description = "Minimum ECS task count for auto scaling"
  type        = number
  default     = 2
}

variable "max_count" {
  description = "Maximum ECS task count for auto scaling"
  type        = number
  default     = 4
}

variable "cpu_target_value" {
  description = "Target CPU utilization percentage for auto scaling"
  type        = number
  default     = 60.0
}

variable "max_cpu_pct" {
  description = "CPU utilization threshold for alarm"
  type        = number
  default     = 85.0
}

variable "max_memory_pct" {
  description = "Memory utilization threshold for alarm"
  type        = number
  default     = 90.0
}

variable "alert_email" {
  description = "Email address for alarm notifications"
  type        = string
  default     = "hubive.you@gmail.com"
}
