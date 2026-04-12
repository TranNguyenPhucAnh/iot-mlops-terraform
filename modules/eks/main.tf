module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = "iot-mlops-cluster"
  cluster_version = "1.35"

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  cluster_endpoint_public_access = true # Để bạn có thể kubectl từ máy nhà

  # Tự động cấp quyền cho IAM Roles for Service Accounts (IRSA)
  enable_irsa = true
 
  enable_cluster_creator_admin_permissions = false

  create_kms_key = false # không tạo mới custom managed key trong KMS, tradeoff không có key để encrypt kubernetes secrets

  access_entries = {
    # Cấp quyền admin cho user đang chạy terraform
    iamadmin = {
      kubernetes_groups = []
      principal_arn     = "arn:aws:iam::408279620390:user/iamadmin"

      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }
   
  create_iam_role = true

  eks_managed_node_groups = {
    # Node group chạy các dịch vụ chính (Jenkins, ArgoCD)
    main = {
      min_size     = 1
      max_size     = 3
      desired_size = 2

      instance_types = ["t3.large"]
      capacity_type  = "SPOT" # Giảm 70% chi phí so với On-demand
    }
  }

  cluster_addons = {
    aws-ebs-csi-driver = {
      most_recent = true
      service_account_role_arn = var.ebs_csi_role_arn  # Role bạn đã có
    }
    metrics-server = {
      most_recent = true
      resolve_conflicts = "OVERWRITE"
    }
  }
}
