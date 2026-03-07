resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.iot_api.id
  name        = "$default"
  auto_deploy = true
}

# 1. Khai báo API Gateway
resource "aws_apigatewayv2_api" "iot_api" {
  name          = "anomalies-detector-api"
  protocol_type = "HTTP"
}
# 2. Tạo Integration với Lambda
resource "aws_apigatewayv2_integration" "lambda_int" {
  api_id           = aws_apigatewayv2_api.iot_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = var.lambda_invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"  # mới hơn, đơn giản hơn 1.0
}
# 3. Tạo Route (Lộ trình cho request)
resource "aws_apigatewayv2_route" "default_route" {
  api_id    = aws_apigatewayv2_api.iot_api.id
  route_key = "POST /predict"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_int.id}"
}
# 4. Cấp quyền cho API Gateway gọi Lambda
resource "aws_lambda_permission" "api_gw" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.lambda_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.iot_api.execution_arn}/*/*/*"
}
