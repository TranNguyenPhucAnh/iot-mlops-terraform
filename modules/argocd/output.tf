output "argocd_status" {
  value = helm_release.argocd.metadata
}
