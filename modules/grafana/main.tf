# ── Contact Point: Telegram ───────────────────────────────────────────────────
resource "grafana_contact_point" "telegram" {
  name = "telegram-iot-alerts"

  telegram {
    token   = var.telegram_bot_token
    chat_id = var.telegram_chat_id
    message = <<-EOT
      🚨 {{ .GroupLabels.severity | toUpper }}: {{ .CommonAnnotations.summary }}
      📍 Device  : {{ .GroupLabels.device }}
      📋 Details : {{ .CommonAnnotations.description }}
      🔗 {{ .ExternalURL }}
    EOT
  }
}

# ── Notification Policy ───────────────────────────────────────────────────────
resource "grafana_notification_policy" "iot" {
  group_by      = ["severity", "device"]
  contact_point = grafana_contact_point.telegram.name

  group_wait      = "30s"
  group_interval  = "5m"
  repeat_interval = "1h"

  # Critical route riêng — gửi ngay, không gom nhóm
  policy {
    matcher {
      label = "severity"
      match = "="
      value = "critical"
    }
    contact_point   = grafana_contact_point.telegram.name
    group_wait      = "0s"
    repeat_interval = "30m"
  }
}

# ── Alert Folder ──────────────────────────────────────────────────────────────
resource "grafana_folder" "iot_alerts" {
  title = "IoT Alerts"
}

# ── Rule Group ────────────────────────────────────────────────────────────────
resource "grafana_rule_group" "bme680" {
  name             = "bme680-anomaly-alerts"
  folder_uid       = grafana_folder.iot_alerts.uid
  interval_seconds = 60

  # ── Rule 1: Anomaly Burst ─────────────────────────────────────────────────
  rule {
    name      = "BME680 Anomaly Burst"
    condition = "C"

    # A: Loki query — trả về time series
    data {
      ref_id = "A"
      relative_time_range {
        from = 300
        to   = 0
      }
      datasource_uid = var.loki_datasource_uid
      model = jsonencode({
        expr         = "sum(count_over_time({device=\"pi3-edge\"} | json | event=`inference_result` | is_anomaly=`true` [5m]))"
        queryType    = "range"
        refId        = "A"
        legendFormat = "anomaly_count"
      })
    }

    # B: Reduce time series → single value
    data {
      ref_id         = "B"
      datasource_uid = "-100"
      relative_time_range {
        from = 300
        to   = 0
      }
      model = jsonencode({
        type       = "reduce"
        refId      = "B"
        expression = "A"
        reducer    = "last"
        settings   = { mode = "dropNN" }
      })
    }

    # C: Threshold trên scalar value
    data {
      ref_id         = "C"
      datasource_uid = "-100"
      relative_time_range {
        from = 300
        to   = 0
      }
      model = jsonencode({
        type       = "threshold"
        refId      = "C"
        expression = "B"
        conditions = [
          {
            evaluator = { type = "gt", params = [3] }
            operator  = { type = "and" }
            query     = { params = ["B"] }
            reducer   = { type = "last" }
            type      = "query"
          }
        ]
      })
    }

    no_data_state  = "OK"
    exec_err_state = "Alerting"
    for            = "2m"

    annotations = {
      summary     = "Phát hiện nhiều anomaly liên tiếp trong 5 phút"
      description = "Pi edge device pi-edge-01 báo cáo bất thường liên tục. Kiểm tra không khí hoặc sensor."
    }

    labels = {
      severity = "warning"
      device   = "pi-edge-01"
      team     = "iot-ml"
    }
  }

  # ── Rule 2: Inference API Silence ────────────────────────────────────────
  rule {
    name      = "BME680 Inference API Silence"
    condition = "C"

    # A: Loki query — trả về time series
    data {
      ref_id = "A"
      relative_time_range {
        from = 900
        to   = 0
      }
      datasource_uid = var.loki_datasource_uid
      model = jsonencode({
        expr         = "sum(count_over_time({device=\"pi3-edge\"} | json | event=`inference_result` [15m]))"
        queryType    = "range"
        refId        = "A"
        legendFormat = "inference_count"
      })
    }

    # B: Reduce time series → single value
    data {
      ref_id         = "B"
      datasource_uid = "-100"
      relative_time_range {
        from = 900
        to   = 0
      }
      model = jsonencode({
        type       = "reduce"
        refId      = "B"
        expression = "A"
        reducer    = "last"
        settings   = { mode = "dropNN" }
      })
    }

    # C: Threshold trên scalar value
    data {
      ref_id         = "C"
      datasource_uid = "-100"
      relative_time_range {
        from = 900
        to   = 0
      }
      model = jsonencode({
        type       = "threshold"
        refId      = "C"
        expression = "B"
        conditions = [
          {
            evaluator = { type = "lt", params = [3] }
            operator  = { type = "and" }
            query     = { params = ["B"] }
            reducer   = { type = "last" }
            type      = "query"
          }
        ]
      })
    }

    no_data_state  = "Alerting"
    exec_err_state = "Alerting"
    for            = "5m"

    annotations = {
      summary     = "Inference API không hoạt động trong 15 phút"
      description = "Không nhận được inference result từ pi-edge-01. Kiểm tra API Gateway, Lambda, hoặc kết nối mạng Pi."
    }

    labels = {
      severity = "critical"
      device   = "pi-edge-01"
      team     = "iot-ml"
    }
  }
}

