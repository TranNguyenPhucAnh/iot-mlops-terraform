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

resource "aws_glue_catalog_table" "predictions_gold" {
  name          = "bme680_predictions_gold"
  database_name = "default"
  table_type    = "EXTERNAL_TABLE"

  parameters = {
    "classification"          = "parquet"
    "projection.enabled"      = "true"
    
    # Cấu hình Projection cho Year, Month, Day
    "projection.year.type"    = "integer"
    "projection.year.range"   = "2026,2030"
    "projection.month.type"   = "integer"
    "projection.month.range"  = "1,12"
    "projection.month.digits" = "2"
    "projection.day.type"     = "integer"
    "projection.day.range"    = "1,31"
    "projection.day.digits"   = "2"
    
    # Bổ sung Projection cho Hour (Cực kỳ quan trọng dựa trên file thực tế)
    "projection.hour.type"    = "integer"
    "projection.hour.range"   = "0,23"
    "projection.hour.digits"  = "2"

    # Template đường dẫn khớp với cấu trúc S3: .../year=2026/month=02/day=21/hour=10/
    "storage.location.template"         = "s3://${var.s3_bucket_name}/gold/bme680_predictions/year=$${year}/month=$${month}/day=$${day}/hour=$${hour}"
  }

  storage_descriptor {
    location      = "s3://${var.s3_bucket_name}/gold/bme680_predictions/"
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"

    ser_de_info {
      name                  = "parquet-serde"
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
    }

    # Danh sách cột khớp chính xác với schema trong file Parquet
    columns {
      name = "device_id"
      type = "string"
    }
    columns {
      name = "timestamp"
      type = "timestamp" # Đã sửa từ string sang timestamp
    }
    columns {
      name = "humidity"
      type = "double"
    }
    columns {
      name = "temperature"
      type = "double"
    }
    columns {
      name = "pressure"
      type = "double"
    }
    columns {
      name = "gas_resistance"
      type = "double"
    }
    columns {
      name = "iaq_score"
      type = "double"
    }
    columns {
      name = "prediction"
      type = "bigint" # Đã sửa sang bigint (int64)
    }
    columns {
      name = "anomaly_score"
      type = "double"
    }
    columns {
      name = "is_anomaly"
      type = "bigint" # Đã sửa sang bigint (int64)
    }
    
    # Các cột tính toán bổ sung từ file
    columns {
      name = "iaq_score_rolling_mean"
      type = "double"
    }
    columns {
      name = "iaq_score_rolling_std"
      type = "double"
    }
    columns {
      name = "temp_humidity_ratio"
      type = "double"
    }
    columns {
      name = "gas_pressure_ratio"
      type = "double"
    }
    columns {
      name = "is_weekend"
      type = "bigint"
    }
    columns {
      name = "version"
      type = "string"
    }
  }

  # Thứ tự Partition Keys phải khớp với cấu trúc thư mục trên S3
  partition_keys {
    name = "year"
    type = "int"
  }
  partition_keys {
    name = "month"
    type = "int"
  }
  partition_keys {
    name = "day"
    type = "int"
  }
  partition_keys {
    name = "hour"
    type = "int"
  }
}
