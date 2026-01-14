# 1. Định nghĩa Policy tùy chỉnh cho Airflow
resource "aws_iam_policy" "airflow_s3_sqs_access" {
  name        = "AirflowAccessPolicy"
  description = "Cho phép Airflow đọc SQS và ghi/đọc S3"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        Effect   = "Allow"
        Resource = var.sqs_arn
      },
      {
        Action   = ["s3:PutObject", "s3:GetObject", "s3:ListBucket"]
        Effect   = "Allow"
        Resource = [var.s3_arn, "${var.s3_arn}/*"]
      }
    ]
  })
}

# 2. IRSA Role cho Airflow
module "airflow_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0" # Bạn nên dùng bản 5.x hoặc 6.x ổn định

  role_name = "airflow-irsa-role"

  # Gắn policy vừa tạo ở trên
  role_policy_arns = {
    custom = aws_iam_policy.airflow_s3_sqs_access.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = var.eks_oidc_provider_arn
      namespace_service_accounts = [
        "airflow:airflow-worker",
        "airflow:airflow-scheduler",
        "airflow:airflow-api-server"
      ]
    }
  }
}

# 3. IRSA Role cho AWS Load Balancer Controller
module "lb_controller_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name                              = "aws-load-balancer-controller"
  attach_load_balancer_controller_policy = true

  oidc_providers = {
    main = {
      provider_arn               = var.eks_oidc_provider_arn
      namespace_service_accounts = ["kube-system:aws-load-balancer-controller"]
    }
  }
}
