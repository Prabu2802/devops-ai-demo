terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.5.0"
}

provider "aws" {
  region = "us-east-1"
}

# VPC
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags = { Name = "demo-vpc" }
}

# Subnets
resource "aws_subnet" "sn1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-east-1a"
  tags = { Name = "sn1" }
}

resource "aws_subnet" "sn2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1b"
  tags = { Name = "sn2" }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags = { Name = "demo-igw" }
}

# Route Table and route to IGW
resource "aws_route_table" "rtone" {
  vpc_id = aws_vpc.main.id
  tags = { Name = "rtone" }
}

resource "aws_route" "default_to_igw" {
  route_table_id         = aws_route_table.rtone.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

# Associate route table with sn1
resource "aws_route_table_association" "rt_assoc_sn1" {
  subnet_id      = aws_subnet.sn1.id
  route_table_id = aws_route_table.rtone.id
}

# Security group allowing SSH (and ICMP optionally)
resource "aws_security_group" "allow_ssh" {
  name        = "allow-ssh"
  description = "Allow SSH from anywhere"
  vpc_id      = aws_vpc.main.id

  ingress {
    description      = "SSH"
    from_port        = 22
    to_port          = 22
    protocol         = "tcp"
    cidr_blocks      = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "allow-ssh" }
}

# Data lookup for latest Ubuntu 24 AMI from Canonical
data "aws_ami" "ubuntu24" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# EC2 Instance in sn1
resource "aws_instance" "ubuntu_instance" {
  ami                    = data.aws_ami.ubuntu24.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.sn1.id
  vpc_security_group_ids = [aws_security_group.allow_ssh.id]
  associate_public_ip_address = true

  tags = {
    Name = "ubuntu24-instance"
  }

  # Optional key_name - attach if provided
  count = var.key_name == "" ? 1 : 1
  provisioner "local-exec" {
    when    = "create"
    command = "echo Instance ${self.id} created"
  }
}
