resource "aws_vpc" "main" {
  cidr_block           = var.cidr_block[0]
  enable_dns_hostnames = true
  tags = {
    Name = var.vpc_name
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags = {
    Name = "IGWcustom_VPC"
  }
}

# ==================== PUBLIC ZONE ====================

resource "aws_subnet" "Public_Subnet1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.cidr_block_public1
  availability_zone       = var.zns[0]
  map_public_ip_on_launch = true
  tags = {
    Name = "Public_Subnet1"
  }
}

resource "aws_subnet" "Public_Subnet2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.cidr_block_public2
  availability_zone       = var.zns[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "Public_Subnet2"
  }
}

resource "aws_route_table" "rt" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = aws_vpc.main.cidr_block
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "Public_RT"
  }
}

# ==================== PRIVATE ZONE ====================

resource "aws_subnet" "private_subnet1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.cidr_block_private1
  availability_zone       = var.zns[0]
  map_public_ip_on_launch = false

  tags = {
    Name = "Private_subnet1"
  }
}

resource "aws_subnet" "private_subnet2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.cidr_block_private2
  availability_zone       = var.zns[1]
  map_public_ip_on_launch = false

  tags = {
    Name = "Private_subnet2"
  }
}

# ==================== EIP ====================

resource "aws_eip" "EIP1" {
  tags = {
    Name = "EIP1"
  }
}

resource "aws_eip" "EIP2" {
  tags = {
    Name = "EIP2"
  }
}

# ==================== NAT GW ====================

resource "aws_nat_gateway" "NATGW1" {
  subnet_id     = aws_subnet.Public_Subnet1.id
  allocation_id = aws_eip.EIP1.id
}

resource "aws_nat_gateway" "NATGW2" {
  subnet_id     = aws_subnet.Public_Subnet2.id
  allocation_id = aws_eip.EIP2.id
}

# ==================== ROUTE TABLE PRIVATE ====================

resource "aws_route_table" "private_rt_1" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = var.public_cidr_block
    nat_gateway_id = aws_nat_gateway.NATGW1.id
  }

  tags = {
    Name = "Private_RT_1"
  }
}

resource "aws_route_table" "private_rt_2" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = var.public_cidr_block
    nat_gateway_id = aws_nat_gateway.NATGW2.id
  }

  tags = {
    Name = "Private_RT_2"
  }
}

# ==================== SECURITY GROUP ====================

resource "aws_security_group" "WebSG" {
  vpc_id      = aws_vpc.main.id
  description = "Security group for web servers"
  tags = {
    Name = "web-server-sg"
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "ALBSG" {
  vpc_id      = aws_vpc.main.id
  description = "Security group for ALBs"
  tags = {
    Name = "alb-sg"
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


# ==================== IAM ====================
resource "aws_iam_role" "ec2_sm" {
  name = "EC2_Role_SSM"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "://amazonaws.com"
        }
      }
    ]
  })
  tags = {
    Name = "EC2_SSM"
  }
}

resource "aws_iam_policy_attachment" "ssm_attachment" {
  name       = "ssm-attachment"
  roles      = [aws_iam_role.ec2_sm.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2RoleforSSM"
}
