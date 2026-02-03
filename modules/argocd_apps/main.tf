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
                targetRevision = "main"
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
        repoURL        = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
        targetRevision = "main"
        path           = "apps/mlflow"
        helm = {
          valueFiles = ["values.yaml"]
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
        syncOptions = [
          "CreateNamespace=true"
        ]
      }
    }
  })
}
