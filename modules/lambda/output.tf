output "lambda_name" {
  value = module.anomalies_lambda.lambda_function_name
}

output "lambda_invoke_arn" {
  value = module.anomalies_lambda.lambda_function_arn
}

