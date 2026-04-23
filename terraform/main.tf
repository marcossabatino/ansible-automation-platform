terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# VPC for the Ansible cluster
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "ansible-vpc"
  }
}

# Subnet for all instances
resource "aws_subnet" "main" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "ansible-subnet"
  }
}

# Internet Gateway for public internet access
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "ansible-igw"
  }
}

# Route table to direct internet traffic through IGW
resource "aws_route_table" "main" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block      = "0.0.0.0/0"
    gateway_id      = aws_internet_gateway.main.id
    description     = "Internet Gateway route"
  }

  tags = {
    Name = "ansible-rt"
  }
}

# Associate route table with subnet
resource "aws_route_table_association" "main" {
  subnet_id      = aws_subnet.main.id
  route_table_id = aws_route_table.main.id
}

# Data source to find latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = [var.ami_filter_name]
  }

  filter {
    name   = "state"
    values = ["available"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# Data source for availability zones
data "aws_availability_zones" "available" {
  state = "available"
}

# SSH Key Pair (uses local public key created in Step 2 of README)
# User must create the key pair manually before running terraform apply
# Command: ssh-keygen -t ed25519 -f ~/.ssh/ansible-automation-platform -N "" -C "ansible@automation-platform"
resource "aws_key_pair" "ansible" {
  key_name   = "ansible-automation-platform"
  public_key = file("${path.module}/../.ssh/ansible-automation-platform.pub")

  lifecycle {
    ignore_changes = [public_key]
  }
}

# Validate SSH key exists before proceeding
resource "null_resource" "validate_ssh_key" {
  provisioner "local-exec" {
    command = <<-EOT
      if [ ! -f "${path.module}/../.ssh/ansible-automation-platform" ]; then
        echo "ERROR: SSH key not found at ${path.module}/../.ssh/ansible-automation-platform"
        echo "Please create the key using the command from Step 2 in README.md:"
        echo ""
        echo "ssh-keygen -t ed25519 -f ~/.ssh/ansible-automation-platform -N \"\" -C \"ansible@automation-platform\""
        echo ""
        exit 1
      fi
      if [ ! -f "${path.module}/../.ssh/ansible-automation-platform.pub" ]; then
        echo "ERROR: SSH public key not found at ${path.module}/../.ssh/ansible-automation-platform.pub"
        exit 1
      fi
    EOT
  }

  depends_on = []
}

# Control Node Instance
resource "aws_instance" "control" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.main.id
  vpc_security_group_ids = [aws_security_group.control.id]
  key_name               = aws_key_pair.ansible.key_name

  user_data = file("${path.module}/user_data/control_node_setup.sh")

  tags = {
    Name = var.control_node_name
  }

  depends_on = [
    aws_internet_gateway.main,
    null_resource.validate_ssh_key
  ]
}

# Managed Node Instances
resource "aws_instance" "managed" {
  count                  = length(var.managed_node_names)
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.main.id
  vpc_security_group_ids = [aws_security_group.managed.id]
  key_name               = aws_key_pair.ansible.key_name

  # Basic setup: install Python for Ansible
  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y python3 sudo
  EOF

  tags = {
    Name = var.managed_node_names[count.index]
  }

  depends_on = [
    aws_internet_gateway.main,
    null_resource.validate_ssh_key
  ]
}
