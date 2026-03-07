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

variable "grafana_url" {
  type        = string
  description = "Grafana Cloud URL"
}

variable "grafana_token" {
  type        = string
  description = "Grafana API token"
  sensitive   = true
}

variable "telegram_bot_token" {
  type        = string
  description = "Telegram bot token"
  sensitive   = true
}

variable "telegram_chat_id" {
  type        = string
  description = "Telegram chat ID"
}

variable "loki_datasource_uid" {
  type        = string
  description = "Loki datasource UID in Grafana"
}

