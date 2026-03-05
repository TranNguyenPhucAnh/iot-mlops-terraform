resource "kubectl_manifest" "grafana_alloy" {
  depends_on = [var.argocd_status]

  yaml_body = yamlencode({
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "grafana-alloy"
      namespace = "argocd"
    }
    spec = {
      project = "default"
      source = {
        repoURL        = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
        path           = "apps/grafana-alloy"
        targetRevision = "main"
        helm = {
          valueFiles = ["values.yaml"]
        }
      }
      ignoreDifferences = [{
        group        = ""
        kind         = "Secret"
        name         = "grafana-cloud-credentials"
        jsonPointers = ["/data"]
      }]
      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = "monitoring"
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
  depends_on = [var.argocd_status]

  yaml_body = yamlencode({
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "airflow"
      namespace = "argocd"
      annotations = {
        "argocd-image-updater.argoproj.io/write-back-method"       = "git:secret:argocd/image-updater-git-creds"
        "argocd-image-updater.argoproj.io/image-list"              = "airflow=408279620390.dkr.ecr.ap-southeast-1.amazonaws.com/iot-mlops-repo"
        "argocd-image-updater.argoproj.io/git-branch" = "main"
        "argocd-image-updater.argoproj.io/airflow.force-update" = "true"
        "argocd-image-updater.argoproj.io/airflow.allow-tags"   = "regexp:^commit-[a-f0-9]{7}$"
        "argocd-image-updater.argoproj.io/airflow.update-strategy" = "latest"
        "argocd-image-updater.argoproj.io/airflow.helm.image-name" = "airflow.images.airflow.repository"
        "argocd-image-updater.argoproj.io/airflow.helm.image-tag"  = "airflow.images.airflow.tag"
        "argocd-image-updater.argoproj.io/airflow.pull-policy" = "Always"
        "argocd.argoproj.io/compare-options" = "IgnoreExtraneous"
      }
    }
    spec = {  # giữ nguyên block 2
      project = "default"
      source = {
        repoURL        = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
        targetRevision = "main"
        path           = "apps/airflow"
        helm = {
          valueFiles = ["values.yaml"] 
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
          "CreateNamespace=true",
          "RespectIgnoreDifferences=true"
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
