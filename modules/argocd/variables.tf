variable "github_app_private_key_content" {
  type        = string
  description = "Nội dung của file .pem"
  sensitive   = true # Rất quan trọng để không lộ key trong log terraform
}
