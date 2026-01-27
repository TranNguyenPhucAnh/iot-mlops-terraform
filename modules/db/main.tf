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
      namespace = "argocd"
    }
    spec = {
      template = {
        spec = {
          containers = [{
            name  = "psql"
            image = "postgres:15-alpine"
            env = [
              { 
                name  = "PGPASSWORD"
                value = "airflow_password" 
              }
            ]
            command = [
              "sh", "-c",
              <<-EOT
                set -e
                
                DB_HOST="${aws_db_instance.airflow_db.address}"
                ADMIN_USER="airflow_user"
                MLFLOW_USER="mlflow_user"
                MLFLOW_PASS="mlflow_password"
                
                echo "Connecting to $DB_HOST..."
                
                # 1. Tạo Database mlflow
                psql -h "$DB_HOST" -U "$ADMIN_USER" -d postgres -tc \
                  "SELECT 1 FROM pg_database WHERE datname = 'mlflow'" | \
                  grep -q 1 || \
                  psql -h "$DB_HOST" -U "$ADMIN_USER" -d postgres \
                  -c "CREATE DATABASE mlflow;"
                
                echo "Database 'mlflow' ready."
                
                # 2. Tạo User mlflow_user với password
                psql -h "$DB_HOST" -U "$ADMIN_USER" -d postgres <<-EOSQL
                  DO \$\$
                  BEGIN
                    IF NOT EXISTS (
                      SELECT FROM pg_catalog.pg_roles WHERE rolname = '$MLFLOW_USER'
                    ) THEN
                      CREATE ROLE $MLFLOW_USER WITH LOGIN PASSWORD '$MLFLOW_PASS';
                      RAISE NOTICE 'User $MLFLOW_USER created';
                    ELSE
                      -- Update password nếu user đã tồn tại
                      ALTER ROLE $MLFLOW_USER WITH PASSWORD '$MLFLOW_PASS';
                      RAISE NOTICE 'User $MLFLOW_USER password updated';
                    END IF;
                  END
                  \$\$;
EOSQL
                
                echo "User '$MLFLOW_USER' ready."
                
                # 3. Grant privileges trên database mlflow
                psql -h "$DB_HOST" -U "$ADMIN_USER" -d mlflow <<-EOSQL
                  GRANT ALL PRIVILEGES ON DATABASE mlflow TO $MLFLOW_USER;
                  GRANT ALL PRIVILEGES ON SCHEMA public TO $MLFLOW_USER;
                  
                  -- Grant cho future tables
                  ALTER DEFAULT PRIVILEGES IN SCHEMA public 
                    GRANT ALL ON TABLES TO $MLFLOW_USER;
                  
                  ALTER DEFAULT PRIVILEGES IN SCHEMA public 
                    GRANT ALL ON SEQUENCES TO $MLFLOW_USER;
                  
                  ALTER DEFAULT PRIVILEGES IN SCHEMA public 
                    GRANT ALL ON FUNCTIONS TO $MLFLOW_USER;
EOSQL
                
                echo "Permissions granted to '$MLFLOW_USER'."
                
                # 4. Verify connection với user mới
                PGPASSWORD="$MLFLOW_PASS" psql -h "$DB_HOST" -U "$MLFLOW_USER" -d mlflow -c "\conninfo"
                
                echo "✅ Database initialization completed successfully!"
              EOT
            ]
          }]
          restartPolicy = "OnFailure"
        }
      }
      backoffLimit = 3  # Tăng lên để retry nếu fail
      ttlSecondsAfterFinished = 3600  # Xóa sau 1 giờ
    }
  })
  
  depends_on = [
    aws_db_instance.airflow_db
  ]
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
