resource "aws_ecr_repository" "shop" {
  name                 = "migratex/shop-tg-8000"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = local.tags
}
