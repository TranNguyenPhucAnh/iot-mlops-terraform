output "argocd_status" {
  value = helm_release.argocd.metadata
}

output "image_updater_status" {
  value = helm_release.argocd_image_updater.metadata
}
