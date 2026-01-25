resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = "argocd"
  create_namespace = true
}

resource "kubernetes_secret_v1" "argocd_github_app" {
  metadata {
    name      = "github-app-repo-creds"
    namespace = "argocd"
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    type                         = base64encode("git")
    url                          = base64encode("https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git")
    githubAppID                  = base64encode("2725998")
    githubAppInstallationID      = base64encode("106040880")
    githubAppPrivateKey          = base64encode(var.github_app_private_key_content)
  }
}
