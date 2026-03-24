# airflow-broker-url (base64 connection string)
resource "kubernetes_secret" "airflow_broker_url" {
  metadata {
    name      = "airflow-broker-url"
    namespace = "airflow"
  }
  type = "Opaque"
  data = {
    connection = var.airflow_broker_url   # Terraform tự base64
  }
}

# airflow-fernet-key
resource "kubernetes_secret" "airflow_fernet_key" {
  metadata {
    name      = "airflow-fernet-key"
    namespace = "airflow"
  }
  type = "Opaque"
  data = {
    fernet-key = var.airflow_fernet_key
  }
}

# github-dags-secret
resource "kubernetes_secret" "github_dags_secret" {
  metadata {
    name      = "github-dags-secret"
    namespace = "airflow"
  }
  type = "Opaque"
  data = {
    GIT_SYNC_USERNAME  = "TranNguyenPhucAnh"
    GIT_SYNC_PASSWORD  = var.github_pat
    GITSYNC_USERNAME   = "TranNguyenPhucAnh"
    GITSYNC_PASSWORD   = var.github_pat
  }
}

# Grafana Cloud credentials (Alloy)
resource "kubernetes_secret" "grafana_cloud_credentials" {
  metadata {
    name      = "grafana-cloud-credentials"
    namespace = "monitoring"
  }
  type = "Opaque"
  data = {
    GRAFANA_LOKI_INSTANCE_ID = "1436459"
    GRAFANA_PROM_INSTANCE_ID = "2881565"
    GRAFANA_OTLP_INSTANCE_ID = "1478666"
    GRAFANA_CLOUD_API_KEY    = var.grafana_cloud_api_key
  }
}

# Jenkins JCasC secrets
resource "kubernetes_secret" "jenkins_jcasc_secrets" {
  metadata {
    name      = "jenkins-jcasc-secrets"
    namespace = "jenkins"
  }
  type = "Opaque"
  data = {
    JENKINS_ADMIN_USER     = "admin"
    JENKINS_ADMIN_PASSWORD = var.jenkins_admin_password
    GITHUB_USERNAME        = "TranNguyenPhucAnh"
    GITHUB_TOKEN           = var.github_pat
    DOCKER_USERNAME        = "bourgeoisie"
    DOCKER_PASSWORD        = var.jenkins_docker_password
  }
}

# DB password (cái còn thiếu)
resource "kubernetes_secret" "airflow_metadata" {
  metadata {
    name      = "airflow-metadata-secret"
    namespace = "airflow"
  }
  type = "Opaque"
  data = {
    db-password = var.airflow_db_password
  }
}

