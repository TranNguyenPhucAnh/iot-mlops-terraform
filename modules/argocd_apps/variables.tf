variable "argocd_status" {
  type        = any
  description = "Trạng thái của ArgoCD để tạo dependency"
  default     = null
}

variable "image_updater_status" {
  type = any
  default = null
}
