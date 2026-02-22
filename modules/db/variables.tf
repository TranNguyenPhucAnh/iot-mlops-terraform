variable "db_sg_id" {
  type = string
}

variable "db_subnet_group" {
  type = string
}

variable "redis_sg_id" {
  type = string
}

variable "redis_subnet_group" {
  type = string
}

variable "s3_bucket_name" {
  description = "S3 bucket name for data lake"
  type        = string
  default     = "iot-bme680-data-lake-prod"
}
