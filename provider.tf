terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  profile = "credits"
  region = "ap-southeast-1"
}

provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    
    # Dùng exec plugin để lấy token (cách này ổn định nhất hiện nay)
    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name]
      command     = "aws"
    }
  }
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name]
    command     = "aws"
  }
}

# Lấy thông tin EKS cluster
#data "aws_eks_cluster" "this" {
 # name = module.eks.cluster_name
#}

#data "aws_eks_cluster_auth" "this" {
 # name = module.eks.cluster_name
#}

# Cấu hình provider Helm trỏ vào EKS
#provider "helm" {
  #kubernetes = {
    #host                   = data.aws_eks_cluster.this.endpoint
   # cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
  #  token                  = data.aws_eks_cluster_auth.this.token
 # }
#}

