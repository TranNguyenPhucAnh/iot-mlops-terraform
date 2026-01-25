resource "aws_s3_bucket" "data_lake" {
  bucket = "iot-bme680-data-lake-${var.environment}"
  force_destroy = true
}
