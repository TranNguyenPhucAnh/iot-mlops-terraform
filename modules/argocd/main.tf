resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = "argocd"
  create_namespace = true
}

resource "kubernetes_secret" "argocd_github_app" {
  metadata {
    name      = "github-app-repo-creds"
    namespace = "argocd"
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  string_data = {
    type          = "git"
    url           = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
    githubAppID   = "2725998"                     # Thay bằng App ID của bạn
    githubAppInstallationID = "106040880"         # Thay bằng Installation ID
    githubAppPrivateKey = var.github_app_private_key_content
  }
}
