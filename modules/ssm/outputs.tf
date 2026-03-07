output "ssm_parameter_name" {
  value       = aws_ssm_parameter.inference_endpoint.name
  description = "SSM key để Pi discover inference endpoint"
}
