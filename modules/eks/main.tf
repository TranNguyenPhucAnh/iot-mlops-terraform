locals {
  cluster_name = "iot-mlops-cluster"
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  # Breaking changes: Bỏ prefix "cluster_"
  name                            = local.cluster_name  # cluster_name
  kubernetes_version              = "1.34"              # cluster_version
  vpc_id                          = var.vpc_id
  subnet_ids                      = var.subnet_ids

  # Endpoint access
  endpoint_public_access          = true                 # cluster_endpoint_public_access
  endpoint_public_access_cidrs    = ["0.0.0.0/0"]       # Default cho kubectl từ local

  # IRSA và permissions (giữ nguyên tên)
  enable_irsa                     = true
  enable_cluster_creator_admin_permissions = true

  # Node groups (di chuyển defaults vào từng group ở v21)
  eks_managed_node_groups = {
    main = {
      min_size      = 1
      max_size      = 3
      desired_size  = 2

      instance_types = ["t3.medium"]
      capacity_type  = "SPOT"  # Giảm 70% chi phí

      # Thêm để ổn định với v21
      create         = true
      create_iam_role = true
      iam_role_name  = "eks-nodegroup-main-${local.cluster_name}"  # Optional
    }
  }

  tags = {
    Environment = "prod"
    Terraform   = "true"
  }
}
