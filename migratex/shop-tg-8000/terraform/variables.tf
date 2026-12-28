variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "aws_account_id" {
  description = "AWS account ID"
  type        = string
  default     = "058744991958"
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
  default     = "vpc-008fa0bd757e9871b"
}

variable "subnet_ids" {
  description = "Subnet IDs for ECS tasks"
  type        = list(string)
  default     = ["subnet-025204e4f22c72ce1", "subnet-0d67eca128c352156"]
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
  description = "App container image URI"
  type        = string
  default     = ""
}

variable "sidecar_image_uris" {
  description = "Map of sidecar name to image URI"
  type        = map(string)
  default = {
    nginx = "nginx:1.30-alpine"
  }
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

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 3
}

variable "alert_email" {
  description = "Email address for CloudWatch alarm notifications"
  type        = string
  default     = "hubive.you@gmail.com"
}
