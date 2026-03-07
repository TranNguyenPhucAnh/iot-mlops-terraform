resource "aws_ecr_repository" "iot_mlops_app" {
  name                 = "iot-mlops-repo"
  force_delete         = true
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
  }
}

resource "aws_ecr_lifecycle_policy" "iot_mlops_app" {
  repository = aws_ecr_repository.iot_mlops_app.name

  policy = jsonencode({
    rules = [
      # Giữ 2 commit images gần nhất — đủ để rollback 1 lần
      {
        rulePriority = 1
        description  = "Giữ 2 commit images gần nhất"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["commit-"]
          countType     = "imageCountMoreThan"
          countNumber   = 2
        }
        action = { type = "expire" }
      },
      # Dọn untagged images sau 1 ngày (dangling layers từ build)
      {
        rulePriority = 2
        description  = "Xóa untagged images sau 1 ngày"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      }
    ]
  })
}

