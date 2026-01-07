output "s3_arn" {
  value = aws_s3_bucket.data_lake.arn
}

output "s3_bucket_id" {
  value = aws_s3_bucket.data_lake.id
}
