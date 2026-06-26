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
}

resource "aws_vpc_security_group_ingress_rule" "allow_http_web" {
  security_group_id = aws_security_group.WebSG.id
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffict_web" {
  security_group_id = aws_security_group.WebSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "ALBSG" {
  vpc_id      = aws_vpc.main.id
  description = "Security group for ALBs"
  tags = {
    Name = "alb-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_http_alb" {
  security_group_id = aws_security_group.ALBSG.id
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffict_alb" {
  security_group_id = aws_security_group.ALBSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}


# ==================== IAM ====================

resource "aws_iam_role" "EC2_Role_SSM" {
  name = "EC2_Role_SSM"

  assume_role_policy = data.aws_iam_policy_document.assume_role.json
  tags = {
    Name = "EC2_SSM"
  }
}

resource "aws_iam_instance_profile" "LT_profile" {
  name = "Launch_template_profile"
  role = aws_iam_role.EC2_Role_SSM.name
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "managed_policy" {
  version = "2012-10-17"

  statement {
    effect = "Allow"
    actions = [
      "ssm:DescribeAssociation",
      "ssm:GetDeployablePatchSnapshotForInstance",
      "ssm:GetDocument",
      "ssm:DescribeDocument",
      "ssm:GetManifest",
      "ssm:GetParameters",
      "ssm:ListAssociations",
      "ssm:ListInstanceAssociations",
      "ssm:PutInventory",
      "ssm:PutComplianceItems",
      "ssm:PutConfigurePackageResult",
      "ssm:UpdateAssociationStatus",
      "ssm:UpdateInstanceAssociationStatus",
      "ssm:UpdateInstanceInformation"
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel"
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "ec2messages:AcknowledgeMessage",
      "ec2messages:DeleteMessage",
      "ec2messages:FailMessage",
      "ec2messages:GetEndpoint",
      "ec2messages:GetMessages",
      "ec2messages:SendReply"
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "cloudwatch:PutMetricData"
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "ec2:DescribeInstanceStatus"
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "ds:CreateComputer",
      "ds:DescribeDirectories"
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams",
      "logs:PutLogEvents"
    ]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "s3:GetBucketLocation",
      "s3:PutObject",
      "s3:GetObject",
      "s3:GetEncryptionConfiguration",
      "s3:AbortMultipartUpload",
      "s3:ListMultipartUploadParts",
      "s3:ListBucket",
      "s3:ListBucketMultipartUploads"
    ]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "SSM_policy" {
  name        = "EC2_SSM-policy"
  description = "allows EC2 to connect to SSM"
  policy      = data.aws_iam_policy_document.managed_policy.json
}

resource "aws_iam_role_policy_attachment" "policy-attach" {
  role       = aws_iam_role.EC2_Role_SSM.name
  policy_arn = aws_iam_policy.SSM_policy.arn
}


# ==================== Target Groups ====================

resource "aws_lb_target_group" "web-tg" {
  name                 = "WebTG"
  port                 = 80
  protocol             = "HTTP"
  vpc_id               = aws_vpc.main.id
  deregistration_delay = var.dereg-delay

  tags = {
    Name = "WebTG"
  }
}

resource "aws_lb" "web-lb" {
  name               = "WebALB"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.ALBSG.id]

  subnets = [aws_subnet.Public_Subnet1.id, aws_subnet.Public_Subnet2.id]

  tags = {
    Name = "WebALB"
  }
}

resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.web-lb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web-tg.arn
  }
}


# ==================== Launch Template ====================
data "aws_ami" "myami" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm*"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_launch_template" "WebLT" {
  name_prefix = "Web_resource_template"

  block_device_mappings {
    device_name = "/dev/sdf"
    ebs {
      volume_size = 8
    }
  }

  iam_instance_profile {
    name = aws_iam_instance_profile.LT_profile.name
  }

  image_id      = data.aws_ami.myami.id
  instance_type = var.instance_type

  monitoring {
    enabled = true
  }

  vpc_security_group_ids = [aws_security_group.WebSG.id]

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "intance-web-template"
    }
  }

  user_data = filebase64("${var.script_path}/script.sh")
}
