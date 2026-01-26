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

# 2. Tạo Database mlflow
resource "postgresql_database" "mlflow_db" {
  name              = "mlflow"
  owner             = postgresql_role.mlflow_user.name
  lc_collate        = "en_US.UTF-8"
  connection_limit  = -1
}

# 3. Tạo User riêng cho mlflow để bảo mật
resource "postgresql_role" "mlflow_user" {
  name     = "mlflow_user"
  login    = true
  password = "mlflow_password" # Nên dùng variable
}

# 4. Cấp quyền
resource "postgresql_grant" "mlflow_privileges" {
  database    = postgresql_database.mlflow_db.name
  role        = postgresql_role.mlflow_user.name
  schema      = "public"
  object_type = "database"
  privileges  = ["ALL"]
}

# 5. Tạo ElastiCache Redis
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
