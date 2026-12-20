data "aws_availability_zones" "available" {
  state = "available"
}
resource "aws_vpc" "v11" {
  cidr_block           = "10.30.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "herox-v11-vpc"
  }
}
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.v11.id
  cidr_block              = "10.30.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true
  tags = { Name = "herox-v11-public-subnet"
  }
}
resource "aws_internet_gateway" "v11" {
  vpc_id = aws_vpc.v11.id
  tags = { Name = "herox-v11-igw"
  }
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.v11.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.v11.id
  }
  tags = { Name = "herox-v11-public-routes"
  }
}
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
