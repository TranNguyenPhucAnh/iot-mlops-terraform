terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.28"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.1"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
      version = "~> 3.0"
    } 
  }
}

provider "aws" {
  profile = "credits"
  region = "ap-southeast-1"
}

# Lấy thông tin EKS cluster
#data "aws_eks_cluster" "this" {
# name = module.eks.cluster_name
#}

#data "aws_eks_cluster_auth" "this" {
 #name = module.eks.cluster_name
#}

# Cấu hình provider Helm trỏ vào EKS
#provider "helm" {
 #kubernetes {
  # host                   = data.aws_eks_cluster.this.endpoint
   #cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
  # token                  = data.aws_eks_cluster_auth.this.token
 # }
#}
