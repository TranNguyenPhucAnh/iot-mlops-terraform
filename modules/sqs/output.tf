output "sqs_arn" {
  value = aws_sqs_queue.sensor_queue.arn
}

output "sqs_url" {
  value = aws_sqs_queue.sensor_queue.id
}
