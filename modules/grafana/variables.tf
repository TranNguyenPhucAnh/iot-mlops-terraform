variable "grafana_url" {
  description = "Grafana Cloud stack URL, e.g. https://your-org.grafana.net"
  type        = string
}

variable "grafana_token" {
  description = "Grafana Service Account token"
  type        = string
  sensitive   = true
}

variable "telegram_bot_token" {
  description = "Telegram Bot API token từ @BotFather"
  type        = string
  sensitive   = true
}

variable "telegram_chat_id" {
  description = "Telegram chat ID nhận alert"
  type        = string
}

variable "loki_datasource_uid" {
  description = "UID của Loki datasource trong Grafana Cloud (Connections → Loki → copy UID từ URL)"
  type        = string
}
