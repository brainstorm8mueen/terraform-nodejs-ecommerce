resource "aws_security_group" "v11" {
  name_prefix = "herox-v11-"
  description = "HTTP frontend only for HeroX v1.1 test"
  vpc_id      = aws_vpc.v11.id
  tags        = { Name = "herox-v11-sg" }
}
resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.v11.id
  description       = "Public HTTP test frontend"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.v11.id
  description       = "Updates, SSM, Docker Hub, MongoDB Atlas"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
