resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = "argocd"
  create_namespace = true
  timeout           = 600
  wait              = true
  wait_for_jobs     = true
  cleanup_on_fail   = true
  force_update      = false
}

resource "kubernetes_secret_v1" "argocd_github_app" {
  depends_on = [helm_release.argocd] # Đợi Helm cài xong ArgoCD rồi mới tạo Secret
  metadata {
    name      = "github-app-repo-creds"
    namespace = "argocd"
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    type                         = "git"
    url                          = "https://github.com/TranNguyenPhucAnh/iot-mlops-manifests.git"
    githubAppID                  = "2725998"
    githubAppInstallationID      = "106040880"
    githubAppPrivateKey          = var.github_app_private_key_content
  }
}

resource "kubernetes_secret_v1" "image_updater_git_creds" {
  metadata {
    name      = "image-updater-git-creds"
    namespace = "argocd"
  }

 type = "kubernetes.io/basic-auth"

  data = {
    username = "TranNguyenPhucAnh"
    password = var.github_pat
  }
}

resource "kubernetes_config_map_v1" "ecr_login_script" {
  metadata {
    name      = "ecr-login-script"
    namespace = "argocd"
  }
  
  data = {
    "ecr-login.sh" = <<-EOT
      #!/bin/sh
      # ECR credentials format: AWS:<password_token>
      export HOME=/tmp
      export AWS_CONFIG_FILE=/tmp/.aws/config
      export AWS_SHARED_CREDENTIALS_FILE=/tmp/.aws/credentials
      mkdir -p /tmp/.aws
      echo "AWS:$(aws ecr get-login-password --region ap-southeast-1)"
    EOT
  }
}

resource "helm_release" "argocd_image_updater" {
  name       = "argocd-image-updater"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-image-updater"
  namespace  = "argocd"
  version    = "0.9.6"
  
  values = [
    yamlencode({
      image = {
        repository = "408279620390.dkr.ecr.ap-southeast-1.amazonaws.com/iot-bme680"
        tag        = "updater-latest"
        pullPolicy = "IfNotPresent"
      }
      
      serviceAccount = {
        create = true
        name   = "argocd-image-updater"
        annotations = {
          "eks.amazonaws.com/role-arn" = var.image_updater_role_arn
        }
      }
      
      config = {
        interval = "2m"
        logLevel = "debug"
        
        registries = [
          {
            name        = "ECR"
            api_url     = "https://408279620390.dkr.ecr.ap-southeast-1.amazonaws.com"
            prefix      = "408279620390.dkr.ecr.ap-southeast-1.amazonaws.com"
            # ✅ Fix: Point to script file, not inline command
            credentials = "ext:/scripts/ecr-login.sh"
            credsexpire = "12h"
          }
        ]
        
        argocd = {
          serverAddr = "argocd-server.argocd.svc.cluster.local"
          insecure   = true
          plaintext  = false
        }
      }
      
      # ✅ Mount script ConfigMap
      volumes = [
        {
          name = "ecr-scripts"
          configMap = {
            name        = "ecr-login-script"
            defaultMode = 493  # 0755 - executable
          }
        }
      ]
      
      volumeMounts = [
        {
          name      = "ecr-scripts"
          mountPath = "/scripts"
          readOnly  = true
        }
      ]
      
      env = [
        {
          name  = "AWS_REGION"
          value = "ap-southeast-1"
        },
        {
          name  = "AWS_DEFAULT_REGION"
          value = "ap-southeast-1"
        },
        # Fix: aws cli không có quyền write vào /.aws khi chạy user 1001
        {
          name  = "AWS_CONFIG_FILE"
          value = "/tmp/.aws/config"
        },
        {
          name  = "AWS_SHARED_CREDENTIALS_FILE"
    	  value = "/tmp/.aws/credentials"
        }
      ]
      
      crds = {
        install = false
        keep    = false
      }
    })
  ]
  
  depends_on = [kubernetes_config_map_v1.ecr_login_script]
}
