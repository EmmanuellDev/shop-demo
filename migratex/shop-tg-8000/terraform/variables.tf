variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "vpc_id" {
  description = "VPC id for the workload"
  type        = string
  default     = "vpc-008fa0bd757e9871b"
}

variable "subnet_ids" {
  description = "Subnet ids where ECS tasks run"
  type        = list(string)
  default     = ["subnet-025204e4f22c72ce1", "subnet-0d67eca128c352156"]
}

variable "route_table_id" {
  description = "Route table id used by the workload subnets (for the S3 Gateway endpoint)"
  type        = string
  default     = "rtb-0b604b5f0d7dfb5cf"
}

variable "alb_arn" {
  description = "ARN of the existing Application Load Balancer"
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:loadbalancer/app/shop-alb/5711ff31b95a3190"
}

variable "listener_arn" {
  description = "ARN of the existing ALB listener"
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:listener/app/shop-alb/5711ff31b95a3190/25052241b31f37a0"
}

variable "source_target_group_arn" {
  description = "ARN of the existing EC2 (instance-type) target group"
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:targetgroup/shop-tg-8000/ec184b33b73fc3af"
}

variable "alb_security_group_id" {
  description = "Security group id attached to the ALB"
  type        = string
  default     = "sg-0c2506d95c72fc633"
}

variable "image_uri" {
  description = "Full URI (including tag) of the container image to deploy"
  type        = string
  default     = "058744991958.dkr.ecr.ap-south-1.amazonaws.com/shop-tg-8000:latest"
}

variable "desired_count" {
  description = "Initial desired task count"
  type        = number
  default     = 2
}

variable "min_count" {
  description = "Minimum task count for auto-scaling"
  type        = number
  default     = 2
}

variable "max_count" {
  description = "Maximum task count for auto-scaling"
  type        = number
  default     = 4
}

variable "scaling_target_cpu" {
  description = "CPU utilisation target (%) for auto-scaling"
  type        = number
  default     = 60
}

variable "log_retention_days" {
  description = "Number of days to retain ECS log group entries"
  type        = number
  default     = 3
}

variable "alert_email" {
  description = "Email address for CloudWatch alarm notifications"
  type        = string
  default     = "hubive.you@gmail.com"
}
