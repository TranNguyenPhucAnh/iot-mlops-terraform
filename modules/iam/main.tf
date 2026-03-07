resource "aws_iam_policy" "airflow_s3_sqs_access" {
  name        = "AirflowAccessPolicy"
  description = "Cho phép Airflow đọc SQS, ghi S3 và pull ECR images"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        Effect   = "Allow"
        Resource = local.all_sqs_arns
      },
      {
        Action   = ["s3:PutObject", "s3:GetObject", "s3:ListBucket"]
        Effect   = "Allow"
        Resource = ["${var.s3_arn}", "${var.s3_arn}/*"]
      },
      {
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:DescribeImages"
        ]
        Effect   = "Allow"
        Resource = "*"
      }
    ]
  })
}

module "airflow_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "AirflowAccessRole"

  role_policy_arns = {
    airflow_s3_sqs = aws_iam_policy.airflow_s3_sqs_access.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = var.eks_oidc_provider_arn
      namespace_service_accounts = [
	"airflow:airflow-worker",
	"airflow:airflow-scheduler",
        "airflow:airflow-webserver"
      ] # ServiceAccount name từ values.yaml
    }
  }
}

# modules/iam/jenkins.tf
module "jenkins_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "jenkins-controller-irsa"

  # Cấp quyền Admin cho cluster để Jenkins có thể deploy (Least privilege sau này tính sau)
  role_policy_arns = {
    policy = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
    # Quyền Login, Build, Push, Pull Image từ ECR (Nhưng không được xóa Repo)
    ecr_policy = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
    s3_policy = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
    lambda_policy = "arn:aws:iam::aws:policy/AWSLambda_FullAccess"
    sqs_policy = "arn:aws:iam::aws:policy/AmazonSQSFullAccess"
  }

  oidc_providers = {
    main = {
      provider_arn               = var.eks_oidc_provider_arn
      namespace_service_accounts = ["jenkins:jenkins-sa"] # Namespace 'jenkins', SA 'jenkins-sa'
    }
  }
}

module "ebs_csi_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "ebs-csi-controller-sa"
  attach_ebs_csi_policy = true

  oidc_providers = {
    main = {
      provider_arn               = var.eks_oidc_provider_arn  # Dùng var
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }
}

module "argocd_updater_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "argocd-image-updater-irsa"

  role_policy_arns = {
    # Chỉ cần quyền Read-Only để check tag mới
    ecr_read = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
  }

  oidc_providers = {
    main = {
      provider_arn               = var.eks_oidc_provider_arn
      namespace_service_accounts = ["argocd:argocd-image-updater"]
    }
  }
}

resource "aws_iam_policy" "grafana_athena_access" {
  name        = "grafana-athena-access"
  description = "Access for Grafana Athena data source"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          # Athena list + query
          "athena:ListWorkGroups",
          "athena:ListDataCatalogs",
          "athena:ListDatabases",
          "athena:ListTableMetadata",
          "athena:GetDataCatalog",
          "athena:GetDatabase",
          "athena:GetTableMetadata",
          "athena:StartQueryExecution",
          "athena:GetQueryExecution",
          "athena:GetQueryResults",
          "athena:GetWorkGroup",          // thêm
          "athena:BatchGetQueryExecution" // khuyến nghị thêm
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "glue:GetDatabase",
          "glue:GetDatabases",
          "glue:GetTable",
          "glue:GetTables",
          "glue:GetPartition",
          "glue:GetPartitions",
          "glue:BatchGetPartition",
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetBucketLocation",
          "s3:GetObject",
          "s3:ListBucket",
          "s3:ListBucketMultipartUploads",
          "s3:AbortMultipartUpload",
          "s3:PutObject",
          "s3:ListMultipartUploadParts",
          "s3:DeleteObject",
        ]
        Resource = [
          "arn:aws:s3:::iot-bme680-data-lake-prod",
          "arn:aws:s3:::iot-bme680-data-lake-prod/*",
          "arn:aws:s3:::iot-bme680-athena-query-results-prod",
          "arn:aws:s3:::iot-bme680-athena-query-results-prod/*",
        ]
      }
    ]
  })
}

module "grafana_athena_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "grafana-athena-access"

  role_policy_arns = {
    grafana_athena = aws_iam_policy.grafana_athena_access.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = var.eks_oidc_provider_arn
      namespace_service_accounts = ["monitoring:grafana-athena-sa"]
    }
  }
}

# 1. Tải Policy chính thức từ AWS
#data "http" "lb_controller_policy" {
 # url = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/main/docs/install/iam_policy.json"
#}

#resource "aws_iam_policy" "load_balancer_controller" {
 # name        = "AWSLoadBalancerControllerIAMPolicy"
  #policy      = data.http.lb_controller_policy.response_body
#}

# 2. Tạo IAM Role cho Service Account (IRSA)
#module "lb_controller_role" {
 # source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  #version = "~> 5.0"

  #role_name                              = "aws-load-balancer-controller"
  #attach_load_balancer_controller_policy = true

  #oidc_providers = {
   # main = {
    #  provider_arn               = var.eks_oidc_provider_arn
   #   namespace_service_accounts = ["kube-system:aws-load-balancer-controller"]
  #  }
 # }
#}
