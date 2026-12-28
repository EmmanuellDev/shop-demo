resource "aws_cloudwatch_log_group" "shop" {
  name              = "/migratex/shop-tg-8000"
  retention_in_days = var.log_retention_days

  tags = local.tags
}
