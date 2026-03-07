resource "kubernetes_namespace_v1" "argocd" {
  metadata {
    name = "argocd"
  }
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

module "ecr" {
  source = "./modules/ecr"
}

module "lambda" {
  source = "./modules/lambda"
}

module "api-gateway" {
  source = "./modules/api-gateway"
  lambda_name = module.lambda.lambda_name
  lambda_invoke_arn = module.lambda.lambda_invoke_arn
}

module "ssm" {
  source = "./modules/ssm"
  predict_endpoint = module.api-gateway.api_endpoint
}

module "grafana" {
  source = "./modules/grafana"
  loki_datasource_uid = var.loki_datasource_uid
  telegram_bot_token = var.telegram_bot_token
  telegram_chat_id = var.telegram_chat_id
  grafana_url = var.grafana_url
  grafana_token = var.grafana_token
}

module "r53" {
  source = "./modules/r53"
  vpc_id = module.vpc.vpc_id
  aws_region = var.aws_region
  rds_address = module.db.rds_address
}

module "argocd" {
  source = "./modules/argocd"

  # Đọc nội dung file tại máy local và truyền vào biến content
  github_app_private_key_content = file("${path.module}/secrets/iot-mlops-anh.2026-01-25.private-key.pem")
  image_updater_role_arn         = module.iam.image_updater_role_arn
  github_pat                     = var.github_pat
}

module "argocd_apps" {
  source = "./modules/argocd_apps"
  argocd_status = module.argocd.argocd_status
  image_updater_status = module.argocd.image_updater_status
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
  s3_bucket_name = module.s3.s3_bucket_id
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
