#output "lb_controller_role_arn" {
 # value = module.lb_controller_role.iam_role_arn
#}

output "ebs_csi_role_arn" {
 value = module.ebs_csi_irsa_role.iam_role_arn
}

output "image_updater_role_arn" {
 value = module.argocd_updater_irsa.iam_role_arn
}
