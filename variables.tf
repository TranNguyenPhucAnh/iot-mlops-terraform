variable "aws_region" {
  default = "ap-southeast-1"
}

variable "project_name" {
  default = "iot-mlops-pro"
}

variable "environment" {
  default = "prod"
}

variable "github_pat" {
  type      = string
  sensitive = true
}
