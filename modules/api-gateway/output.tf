output "api_endpoint" {
  value = "${aws_apigatewayv2_api.iot_api.api_endpoint}/predict"
}
