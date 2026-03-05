locals {
  # ARNs Terraform-managed
  terraform_sqs_arns = [var.sqs_arn]  # Hiện tại của bạn
  
  # External SQS ARNs (hardcode hoặc var)
  external_sqs_arns = [
    "arn:aws:sqs:ap-southeast-1:408279620390:IoT_BME680",
    # Thêm SQS khác: "arn:aws:sqs:ap-southeast-1:123456789012:another-queue",
  ]
  
  # Tổng hợp tất cả
  all_sqs_arns = concat(local.terraform_sqs_arns, local.external_sqs_arns)
}

