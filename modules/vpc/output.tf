output "vpc_id" {
  value = module.vpc.vpc_id # Nếu bạn dùng module official bên trong
}

output "private_subnets" {
  value = module.vpc.private_subnets
}

output "db_subnet_group_name" {
  value = aws_db_subnet_group.main.id
}

output "redis_subnet_group_name" {
  value = aws_elasticache_subnet_group.main.id   
}

output "rds_sg_id" {
  value = aws_security_group.rds_sg.id
}

output "redis_sg_id" {
  value = aws_security_group.redis_sg.id
}
