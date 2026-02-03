resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = "argocd"
  create_namespace = true
  metadata:
    annotations:
      argocd-image-updater.argoproj.io/image-list: airflow-image=408279620390.dkr.ecr.ap-southeast-1.amazonaws.com/iot-mlops-repo
      argocd-image-updater.argoproj.io/airflow-image.update-strategy: latest
}

resource "kubernetes_secret_v1" "argocd_github_app" {
  depends_on = [helm_release.argocd] # Đợi Helm cài xong ArgoCD rồi mới tạo Secret
  metadata {
    name      = "github-app-repo-creds"
    namespace = "argocd"
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    type                         = "git"
    url                          = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
    githubAppID                  = "2725998"
    githubAppInstallationID      = "106040880"
    githubAppPrivateKey          = var.github_app_private_key_content
  }
}
