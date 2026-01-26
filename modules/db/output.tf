output "rds_address" {
  value = aws_db_instance.airflow_db.address
}

output "db_username" {
  value = aws_db_instance.airflow_db.username
}

output "db_password" {
  value = aws_db_instance.airflow_db.password
}
