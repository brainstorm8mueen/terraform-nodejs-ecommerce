data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "herox" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "herox-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.herox.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "herox-public-subnet"
  }
}

resource "aws_internet_gateway" "herox" {
  vpc_id = aws_vpc.herox.id

  tags = {
    Name = "herox-internet-gateway"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.herox.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.herox.id
  }

  tags = {
    Name = "herox-public-route-table"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
