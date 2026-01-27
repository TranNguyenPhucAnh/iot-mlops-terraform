# 1. Tạo RDS Postgres
resource "aws_db_instance" "airflow_db" {
  allocated_storage    = 20
  engine               = "postgres"
  engine_version       = "18.1"
  instance_class       = "db.t3.micro" # Tiết kiệm nhất
  db_name              = "airflow"
  username             = "airflow_user"
  password             = "airflow_password" # Nên dùng Secrets Manager sau này
  skip_final_snapshot  = true
  vpc_security_group_ids = [var.db_sg_id]
  db_subnet_group_name = var.db_subnet_group
}

resource "kubectl_manifest" "db_init_mlflow" {
  yaml_body = yamlencode({
    apiVersion = "batch/v1"
    kind       = "Job"
    metadata = {
      name      = "init-mlflow-db"
      namespace = "argocd" # Hoặc namespace nào bạn thích
    }
    spec = {
      template = {
        spec = {
          containers = [{
            name  = "psql"
            image = "postgres:15-alpine"
            env = [
              { name = "PGPASSWORD", value = "airflow_password" } # Pass của user admin RDS
            ]
            command = [
              "sh", "-c",
              <<-EOT
                # 1. Tạo Database mlflow nếu chưa có
                psql -h ${aws_db_instance.airflow_db.address} -U airflow_user -d postgres -tc "SELECT 1 FROM pg_database WHERE datname = 'mlflow'" | grep -q 1 || psql -h ${aws_db_instance.airflow_db.address} -U airflow_user -d postgres -c "CREATE DATABASE mlflow;"
                
                # 2. Tạo User mlflow_user nếu chưa có và set password
                psql -h ${aws_db_instance.airflow_db.address} -U airflow_user -d postgres -c "DO \$$ BEGIN IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'mlflow_user') THEN CREATE ROLE mlflow_user WITH LOGIN PASSWORD 'mlflow_password'; END IF; END \$$;"
                
                # 3. Cấp quyền cho user trên database mlflow
                psql -h ${aws_db_instance.airflow_db.address} -U airflow_user -d mlflow -c "GRANT ALL PRIVILEGES ON SCHEMA public TO mlflow_user;"
              EOT
            ]
          }]
          restartPolicy = "OnFailure"
        }
      }
      backoffLimit = 1
    }
  })
}

# 2. Tạo ElastiCache Redis
resource "aws_elasticache_cluster" "airflow_redis" {
  cluster_id           = "airflow-redis"
  engine               = "redis"
  node_type            = "cache.t3.micro"
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
  port                 = 6379
  security_group_ids   = [var.redis_sg_id]
  subnet_group_name    = var.redis_subnet_group
}
