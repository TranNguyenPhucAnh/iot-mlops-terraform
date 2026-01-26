terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubectl = {
      source  = "gavinbunney/kubectl"
      version = ">= 1.14.0"
    }
    postgresql = {
      source  = "cyrilgdn/postgresql"
      version = "~> 1.25.0" # Hoặc version bạn mong muốn
    }
  }
}

provider "aws" {
  profile = "credits"
  region = "ap-southeast-1"
}

provider "kubectl" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
  load_config_file       = false

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name]
    command     = "aws"
  }
}

provider "helm" {
  kubernetes = {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    
    # Dùng exec plugin để lấy token (cách này ổn định nhất hiện nay)
    exec = {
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

provider "postgresql" {
  host            = module.db.rds_address
  port            = 5432
  database        = "airflow" # Kết nối vào db mặc định để khởi tạo
  username        = module.db.db_username
  password        = module.db.db_password
  sslmode         = "require"
  connect_timeout = 15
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
