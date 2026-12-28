resource "aws_security_group" "tasks" {
  name        = "migratex-shop-tg-8000-tasks"
  description = "Security group for shop Fargate tasks"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Allow ALB to reach nginx on port 8000"
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [var.alb_security_group_id]
  }

  egress {
    description = "Allow HTTPS outbound for AWS APIs and image pulls"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow HTTP outbound"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.tags, { Name = "migratex-shop-tg-8000-tasks" })
}
