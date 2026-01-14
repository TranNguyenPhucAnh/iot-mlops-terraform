module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = "eks-iot-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["ap-southeast-1a", "ap-southeast-1b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true # Tiết kiệm chi phí (chỉ dùng 1 NAT thay vì 2)

  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
  }
}

# Subnet Group cho RDS (Dùng các private subnets)
resource "aws_db_subnet_group" "main" {
  name       = "airflow-db-subnet-group"
  subnet_ids = module.vpc.private_subnets
}

# Subnet Group cho Redis
resource "aws_elasticache_subnet_group" "main" {
  name       = "airflow-redis-subnet-group"
  subnet_ids = module.vpc.private_subnets
}

# Security Group cho RDS (Chỉ cho phép EKS Nodes truy cập)
resource "aws_security_group" "rds_sg" {
  name   = "airflow-rds-sg"
  vpc_id = module.vpc.vpc_id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [var.eks_node_sg_id] # Lấy từ module EKS
  }
}

# Security Group cho Redis
resource "aws_security_group" "redis_sg" {
  name   = "airflow-redis-sg"
  vpc_id = module.vpc.vpc_id

  ingress {
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [var.eks_node_sg_id]
  }
}
