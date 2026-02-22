resource "aws_s3_bucket" "data_lake" {
  bucket = "iot-bme680-data-lake-${var.environment}"
  force_destroy = true
}

resource "aws_s3_bucket" "athena_query_results" {
  bucket = "iot-bme680-athena-query-results-${var.environment}"
  force_destroy = true
 }
