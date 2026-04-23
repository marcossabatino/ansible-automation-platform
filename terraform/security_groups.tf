# Security group for control node
resource "aws_security_group" "control" {
  name        = "ansible-control-sg"
  description = "Security group for Ansible control node"
  vpc_id      = aws_vpc.main.id

  # Allow SSH from specified CIDR (default: anywhere)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
    description = "SSH access"
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name = "ansible-control-sg"
  }
}

# Security group for managed nodes
resource "aws_security_group" "managed" {
  name        = "ansible-managed-sg"
  description = "Security group for Ansible managed nodes"
  vpc_id      = aws_vpc.main.id

  # Allow SSH only from control node
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.control.id]
    description     = "SSH from control node"
  }

  # Allow HTTP traffic (for nginx validation)
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP access for validation"
  }

  # Allow HTTPS traffic
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS access"
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name = "ansible-managed-sg"
  }
}
