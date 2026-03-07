resource "aws_ssm_parameter" "inference_endpoint" {
  name  = "/iot/bme680/inference_endpoint"
  type  = "String"
  value = "${var.predict_endpoint}/predict"
}
