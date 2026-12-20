resource "aws_security_group" "herox" {
  name_prefix = "herox-ecommerce-"
  description = "Security group for HeroX e-commerce EC2"
  vpc_id      = aws_vpc.herox.id

  tags = {
    Name = "herox-ecommerce-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.herox.id

  description = "Public HTTP access to frontend"

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.herox.id

  description = "Outbound access for updates, Docker Hub and MongoDB Atlas"

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}
