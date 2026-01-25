# Application cho Jenkins
resource "kubernetes_manifest" "argocd_app_jenkins" {
  depends_on = [helm_release.argocd]
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "jenkins"
      namespace = "argocd"
      finalizers = [
        "resources-finalizer.argocd.argoproj.io"
      ]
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
          "PrunePropagationPolicy=foreground",
          "Prune=true",
          "Replace=true",
          "ServerSideApply=true",
          "ApplyOutOfSyncOnly=true"
        ]
        retry = {
          limit = 5
          backoff = {
            duration    = "5s"
            factor      = 2
            maxDuration = "3m"
          }
        }
      }
    }
  }
}

# Application cho Airflow
resource "kubernetes_manifest" "argocd_app_airflow" {
  depends_on = [helm_release.argocd]
  manifest = {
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
          valueFiles = ["values.yml"] # Lưu ý ở đây là .yml theo file bạn gửi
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
  }
}
