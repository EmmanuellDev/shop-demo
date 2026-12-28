terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  tags = {
    "migratex:workload"  = "shop-tg-8000"
    "migratex:plan-hash" = "46801512104e38b7d9a829a159100284aad920f2e7f5e2284d74e3cb8b7a3351"
  }
}
