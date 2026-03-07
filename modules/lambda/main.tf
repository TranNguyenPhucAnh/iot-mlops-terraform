resource "aws_lambda_function" "anomalies_detection" {
  timeout      = 30    # đổi từ 3 → 30
  memory_size  = 512   # đổi từ 128 → 512
  architectures = ["x86_64"]
}
