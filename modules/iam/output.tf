output "lb_controller_role_arn" {
  value = module.lb_controller_role.iam_role_arn
}

output "airflow_role_arn" {
  description = "ARN của IAM Role cho Airflow"
  value       = module.airflow_irsa_role.iam_role_arn
}
