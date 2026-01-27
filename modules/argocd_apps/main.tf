resource "kubectl_manifest" "jenkins" {
    # Vẫn giữ dependency để đảm bảo ArgoCD có trước
    depends_on = [var.argocd_status]

    yaml_body = yamlencode({
        apiVersion = "argoproj.io/v1alpha1"
        kind       = "Application"
        metadata = {
            name      = "jenkins"
            namespace = "argocd"
            finalizers = ["resources-finalizer.argocd.argoproj.io"]
        }
        spec = {
            project = "default"
            source = {
                repoURL        = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
                targetRevision = "HEAD"
                path           = "apps/jenkins"
                helm = {
                    valueFiles = ["values.yaml"]
                }
            }
            destination = {
                server    = "https://kubernetes.default.svc"
                namespace = "jenkins"
            }
            syncPolicy = {
                automated = {
                    prune    = true
                    selfHeal = true
                }
                syncOptions = [
                    "CreateNamespace=true",
                    "ServerSideApply=true"
                ]
            }
        }
    })
}

resource "kubectl_manifest" "airflow" {
  # Đảm bảo ArgoCD (và CRD Application) đã sẵn sàng trước khi tạo manifest
  depends_on = [var.argocd_status]

  yaml_body = yamlencode({
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "airflow"
      namespace = "argocd"
    }
    spec = {
      project = "default"
      source = {
        repoURL        = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
        targetRevision = "main"
        path           = "apps/airflow"
        helm = {
          valueFiles = ["values.yml"] # Giữ nguyên extension .yml như file bạn gửi
        }
      }
      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = "airflow"
      }
      syncPolicy = {
        automated = {
          prune    = true
          selfHeal = true
        }
        syncOptions = [
          "CreateNamespace=true"
        ]
      }
    }
  })
}

resource "kubectl_manifest" "mlflow_app" {
  depends_on = [var.argocd_status]

  yaml_body = yamlencode({
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "mlflow"
      namespace = "argocd"
    }
    spec = {
      project = "default"
      source = {
        repoURL        = "https://community-charts.github.io/helm-charts"
        chart          = "mlflow"
        targetRevision = "1.8.1"
        helm = {
          values = yamlencode({
            # Cấu hình Artifact Storage (S3)
            defaultArtifactRoot = "s3://iot-bme680-data-lake-prod/mlflow-artifacts"
            
            # Cấu hình Backend Store (RDS Postgres)
            # Format: postgresql://airflow_user:airflow_password@host:port/database
            backendStore = {
              postgres = {
                enabled: true
                host: "db.airflow.local.iot-mlops-dns"
                port: 5432
                database: "mlflow"
                user: "mlflow_user"
                password: "mlflow_password"
              }
            }

            # Gán IAM Role (IRSA) để MLflow có quyền ghi file vào S3
            serviceAccount = {
              create = true
              annotations = {
                "eks.amazonaws.com/role-arn" = "arn:aws:iam::408279620390:role/AirflowAccessRole"
              }
            }

            # Cấu hình Artifact Storage (S3)
            artifactRoot = {
              s3 = {
                enabled = true
                bucket = "iot-bme680-data-lake-prod"
                path   = "mlflow-artifacts"
              }
            }

            # Tài nguyên cho Pod
            resources = {
              requests = {
                cpu    = "500m"
                memory = "512Mi"
              }
            }
          })
        }
      }
      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = "mlflow"
      }
      syncPolicy = {
        automated = {
          prune    = true
          selfHeal = true
        }
        syncOptions = ["CreateNamespace=true"]
      }
    }
  })
}
