locals {
  config_files = fileset(path.module, "configs/*.yaml")
}

# 1. Gọi Module VPC
module "vpc" {
  source = "./modules/vpc"
  eks_node_sg_id = module.eks.eks_node_sg_id
}

# 2. Gọi Module EKS và truyền subnet_id từ module VPC vào
module "eks" {
  source     = "./modules/eks"
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets
  ebs_csi_role_arn = module.iam.ebs_csi_role_arn
}

# 3. Gọi các module khác
module "s3" {
  source      = "./modules/s3"
  environment = var.environment
}

module "sqs" {
  source = "./modules/sqs"
}

module "iam" {
  source = "./modules/iam"
  s3_arn = module.s3.s3_arn
  sqs_arn = module.sqs.sqs_arn
  eks_oidc_provider_arn = module.eks.oidc_provider_arn
}

module "db" {
  source = "./modules/db"
  db_sg_id = module.vpc.rds_sg_id
  db_subnet_group = module.vpc.db_subnet_group_name
  redis_sg_id = module.vpc.redis_sg_id
  redis_subnet_group = module.vpc.redis_subnet_group_name
}

resource "kubernetes_config_map_v1" "jenkins-custom-casc-config" {
  metadata {
    name      = "jenkins-custom-casc-config"
    namespace = "jenkins"
    labels = {
      apps = "jenkins"
    }
  }

  data = {
    for file in local.config_files :
    basename(file) => file("${path.module}/${file}")
  }

  depends_on = [module.eks.cluster_endpoint]
}

#resource "helm_release" "aws_lb_controller" {
 # name       = "aws-load-balancer-controller"
 # repository = "https://aws.github.io/eks-charts"
 # chart      = "aws-load-balancer-controller"
 # namespace  = "kube-system"

  #set = [ 
   # {
    #  name  = "clusterName"
     # value = module.eks.cluster_name
   # },
   # {
   #   name  = "serviceAccount.create"
   #   value = "true"
   # },
   # {
   #   name  = "serviceAccount.name"
   #   value = "aws-load-balancer-controller"
   # },
   # {
   #   name  = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
   #   value = module.iam.lb_controller_role_arn
   # }
 # ]
#}
