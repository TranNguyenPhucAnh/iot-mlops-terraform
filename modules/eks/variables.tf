variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "ebs_csi_role_arn" {
 type = string
}
