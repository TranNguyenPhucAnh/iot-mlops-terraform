locals {
  ecr_repositories = {
    iot_mlops_app = {
      name = "iot-mlops-repo"
    }
    iot_bme680_app = {
      name = "iot-bme680"
    }
  }

  ecr_lifecycle_policy = {
    rules = [
      {
        rulePriority = 1
        description  = "Giữ 2 commit images gần nhất"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["commit-"]
          countType     = "imageCountMoreThan"
          countNumber   = 2
        }
        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Xóa untagged images sau 1 ngày"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = {
          type = "expire"
        }
      }
    ]
  }
}

resource "aws_ecr_repository" "this" {
  for_each = local.ecr_repositories

  name                 = each.value.name
  force_delete         = true
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
  # Bỏ encryption_configuration nếu AWS managed key là đủ
  # Nếu muốn customer managed key thì thêm kms_key = var.kms_key_arn
}

resource "aws_ecr_lifecycle_policy" "this" {
  for_each = aws_ecr_repository.this

  repository = each.value.name
  policy     = jsonencode(local.ecr_lifecycle_policy)
}
