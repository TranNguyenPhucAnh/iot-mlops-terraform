resource "aws_ecr_repository" "iot_mlops_app" {
  name                 = "iot-mlops-repo" # Tên repo của bạn
  force_delete = true # Cho phép xóa repo kể cả khi đang có ảnh
  image_tag_mutability = "MUTABLE"        # Cho phép ghi đè tag (ví dụ tag 'latest')

  image_scanning_configuration {
    scan_on_push = true # Tự động scan lỗi bảo mật khi Jenkins push image lên
  }

  encryption_configuration {
    encryption_type = "KMS" # Bảo mật hơn bằng cách mã hóa dữ liệu
  }
}

# Chính sách dọn dẹp (Lifecycle Policy)
resource "aws_ecr_lifecycle_policy" "cleanup_policy" {
  repository = aws_ecr_repository.iot_mlops_app.name

  policy = <<EOF
{
    "rules": [
        {
            "rulePriority": 1,
            "description": "Keep last 10 images",
            "selection": {
                "tagStatus": "any",
                "countType": "imageCountMoreThan",
                "countNumber": 10
            },
            "action": {
                "type": "expire"
            }
        }
    ]
}
EOF
}
