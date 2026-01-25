resource "aws_route53_zone" "private" {
  name = "iot-mlops-dns"
  force_destroy = true # Tự động xóa sạch mọi record (kể cả tạo tay) trước khi xóa Zone

  vpc {
    vpc_id     = var.vpc_id         # Lấy động từ output của module vpc
    vpc_region = var.aws_region     # Bạn có thể dùng var.aws_region nếu có
  }
}

resource "aws_route53_record" "rds_endpoint" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "db.airflow.local"
  type    = "CNAME"
  ttl     = "300"
  records = [var.rds_address]
}
