module "anomalies_lambda" {
  source  = "terraform-aws-modules/lambda/aws"
  version = "~> 6.0"

  function_name = "anomalies-detection"
  description   = "Detection anomalies từ IoT BME680"
  role_name     = "anomalies-detection-role"  # Tự tạo role

  package_type = "Image"
  image_uri    = "408279620390.dkr.ecr.ap-southeast-1.amazonaws.com/iot-bme680:lambda-latest"
  timeout      = 30
  memory_size  = 512
  architectures = ["x86_64"]

  create_package = false  # ← Fix lỗi "source_path null", skip ZIP build

  # Policy tùy chỉnh (logs + ECR pull, thêm nếu cần IoT/S3)
  attach_policy_json = true
  policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:ap-southeast-1:408279620390:*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:DescribeImages"
        ]
        Resource = "*"
      }
    ]
  })
}

