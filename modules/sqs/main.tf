resource "aws_sqs_queue" "sensor_queue" {
  name                      = "bme680-sensor-data"
  message_retention_seconds = 86400
  receive_wait_time_seconds = 10 # Long polling để tiết kiệm chi phí
}
