#Provider

terraform {
  required_version = ">= 1.3.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws" 
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# VPC

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "main-vpc" }
}
  
resource "aws_internet_gateway" "igw" {   
  vpc_id = aws_vpc.main.id
  tags = { Name = "main-igw" }
}

# SUBNETS

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  map_public_ip_on_launch = true
  availability_zone       = data.aws_availability_zones.available.names[0]
  tags = { Name = "public-subnet" }
}

resource "aws_subnet" "public_2" {
  vpc_id = aws_vpc.main.id
  cidr_block = var.public_2_subnet_cidr
  map_public_ip_on_launch = true
  availability_zone = data.aws_availability_zones.available.names[1]
  tags = {
    Name = "public-2-subnet"
  }
}

resource "aws_subnet" "private" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_cidr
  map_public_ip_on_launch = false
  availability_zone       = data.aws_availability_zones.available.names[1]
  tags = { Name = "private-subnet" }
}

data "aws_availability_zones" "available" {}

# NACL

# Public Subnet NACL

resource "aws_network_acl" "public_nacl" {
vpc_id = aws_vpc.main.id
subnet_ids = [aws_subnet.public.id]
ingress {
rule_no = 100
protocol = "tcp"
action = "allow"
cidr_block = "0.0.0.0/0"
from_port = 80
to_port = 80
}

ingress {
rule_no = 110
protocol = "tcp"
action = "allow"
cidr_block = var.my_ip_cidr
from_port = 3389
to_port = 3389
}


ingress {
rule_no = 120
protocol = "tcp"
action = "allow"
cidr_block = "0.0.0.0/0"
from_port = 1024
to_port = 65535
}


egress {
rule_no = 100
protocol = "-1"
action = "allow"
cidr_block = "0.0.0.0/0"
from_port = 0
to_port = 0
}
}

# Private Subnet NACL
resource "aws_network_acl" "private_nacl" {
vpc_id = aws_vpc.main.id
subnet_ids = [aws_subnet.private.id]

ingress {
rule_no = 100
protocol = "tcp"
action = "allow"
cidr_block = var.public_subnet_cidr
from_port = 3389
to_port = 3389
}


ingress {
rule_no = 110
protocol = "tcp"
action = "allow"
cidr_block = "0.0.0.0/0"
from_port = 1024
to_port = 65535
}

ingress {
rule_no = 120
protocol = "tcp"
action = "allow"
cidr_block = "0.0.0.0/0" 
from_port = 80
to_port = 80
}

ingress {
rule_no = 130
protocol = "tcp"
action = "allow"
cidr_block = var.public_subnet_cidr
from_port = 443
to_port = 443
}

egress {
rule_no = 110
protocol = "-1"
action = "allow"
cidr_block = "0.0.0.0/0"
from_port = 0
to_port = 0
}
}

# # ROUTE TABLES

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  tags = { Name = "public-rt" }
}

resource "aws_route" "public_igw" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_2_assoc" {
  subnet_id = aws_subnet.public_2.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id
  tags = { Name = "private-rt" }
}

resource "aws_route_table_association" "private_assoc" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}


# SECURITY GROUPS

# PUBLIC INSTANCE SG
resource "aws_security_group" "public_sg" {
  name        = "public-sg"
  description = "Allow RDP from my IP"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "public-instance-sg" }
}

# PRIVATE INSTANCE SG
resource "aws_security_group" "private_sg" {
  name        = "private-sg"
  description = "Allow RDP only from public SG"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 3389
    to_port         = 3389
    protocol        = "tcp"
    security_groups = [aws_security_group.public_sg.id]
  }

  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    #cidr_blocks = [ var.public_subnet_cidr, var.public_2_subnet_cidr ]
    security_groups = [ aws_security_group.alb_sg.id ]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "private-instance-sg" }
}

#ALB SG

resource "aws_security_group" "alb_sg" {
  vpc_id = aws_vpc.main.id
  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name= "alb-sg"
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
}

# Key pair 

resource "aws_key_pair" "Key" {
  key_name = "demo_key"
  public_key = file("demo_key.pub")
}

# PUBLIC EC2 (JUMPBOX)

resource "aws_instance" "public_win" {
  ami           = var.windows_ami
  instance_type = "t3.small"
  subnet_id     = aws_subnet.public.id
  key_name      = var.key_name

  vpc_security_group_ids = [aws_security_group.public_sg.id]

  tags = { Name = "public-windows" }
} 

# PRIVATE EC2 WITH IIS 

resource "aws_instance" "private_win" {
  ami           = var.windows_ami
  instance_type = "t3.small"
  subnet_id     = aws_subnet.private.id
  key_name      = var.key_name
  vpc_security_group_ids = [aws_security_group.private_sg.id]

  tags = { Name = "private-windows" }
}

# APPLICATION LOAD BALANCER

resource "aws_alb" "alb" {
  name = "public-alb"
  load_balancer_type = "application"
  internal = false
  subnets = [ aws_subnet.public.id , aws_subnet.public_2.id ]
  tags = { Name = "public-alb" }
  security_groups = [ aws_security_group.alb_sg.id ]
}

resource "aws_alb_target_group" "tg" {
  name = "alb-tg"
  port = 80
  target_type = "instance"
  protocol = "HTTP"
  vpc_id = aws_vpc.main.id

#   health_check {
#   path = "/index.html"
#   port = "80"
#   protocol = "HTTP"
#   healthy_threshold = 2
#   unhealthy_threshold = 2
#   timeout = 5
#   interval = 10
# }
}

resource "aws_alb_target_group_attachment" "attach" {
  target_group_arn = aws_alb_target_group.tg.arn
  target_id = aws_instance.private_win.id
  port = 80
}

resource "aws_alb_listener" "http_listener" {
  load_balancer_arn = aws_alb.alb.arn
  port = 80
  protocol = "HTTP"
  default_action {
    type ="forward"
    target_group_arn = aws_alb_target_group.tg.arn
  }
}


# S3 BUCKET

resource "aws_s3_bucket" "private_bucket" {
  bucket = "my-private-bucket-${random_id.bucket.hex}"
 #acl    = "private"
}

resource "random_id" "bucket" {
  byte_length = 4
}

#S3 endpoints

resource "aws_vpc_endpoint" "s3_endpoint" {
  vpc_id = aws_vpc.main.id
  service_name = "com.amazonaws.${var.region}.s3"
  vpc_endpoint_type = "Gateway"

  #Attach to private instance route table
  route_table_ids = [
    aws_route_table.private.id
  ]
  tags = {
    Name="s3_endpoint_demo"
  }
}

# resource "aws_dynamodb_table" "tf_lock" {
#   name = "terraform-locks"
#   billing_mode = "PAY_PER_REQUEST"
#   hash_key = "LockID"
# }
