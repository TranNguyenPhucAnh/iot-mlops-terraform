resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = "argocd"
  create_namespace = true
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
