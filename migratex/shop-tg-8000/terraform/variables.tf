variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "ap-south-1"
}

variable "vpc_id" {
  description = "VPC ID for the workload."
  type        = string
  default     = "vpc-008fa0bd757e9871b"
}

variable "subnet_ids" {
  description = "Subnet IDs for the ECS service (public subnets)."
  type        = list(string)
  default     = ["subnet-025204e4f22c72ce1", "subnet-0d67eca128c352156"]
}

variable "image_uri" {
  description = "Full URI (with tag) for the app container image."
  type        = string
  default     = ""
}

variable "sidecar_image_uris" {
  description = "Map of sidecar name to image URI."
  type        = map(string)
  default = {
    nginx = "nginx:1.30-alpine"
  }
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 3
}

variable "alarm_actions" {
  description = "List of SNS topic ARNs for alarm actions."
  type        = list(string)
  default     = []
}

variable "alert_email" {
  description = "Email address for alarm notifications."
  type        = string
  default     = "hubive.you@gmail.com"
}

variable "listener_arn" {
  description = "ARN of the existing ALB listener."
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:listener/app/shop-alb/5711ff31b95a3190/25052241b31f37a0"
}

variable "load_balancer_arn" {
  description = "ARN of the existing ALB."
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:loadbalancer/app/shop-alb/5711ff31b95a3190"
}

variable "alb_security_group_id" {
  description = "Security group ID of the existing ALB."
  type        = string
  default     = "sg-0c2506d95c72fc633"
}

variable "source_target_group_arn" {
  description = "ARN of the existing EC2 instance-type target group."
  type        = string
  default     = "arn:aws:elasticloadbalancing:ap-south-1:058744991958:targetgroup/shop-tg-8000/ec184b33b73fc3af"
}
