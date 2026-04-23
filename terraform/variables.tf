variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-2"
}

variable "allowed_cidr" {
  description = "CIDR block allowed to SSH to control node"
  type        = string
  default     = "0.0.0.0/0"
  # Change this to your IP: e.g., "203.0.113.0/32"
}

variable "instance_type" {
  description = "EC2 instance type (t3.micro is eligible for AWS free tier)"
  type        = string
  default     = "t3.micro"
}

variable "ami_filter_name" {
  description = "AMI name filter for Amazon Linux 2023"
  type        = string
  default     = "al2023-ami-*"
}

variable "control_node_name" {
  description = "Name tag for the Ansible control node"
  type        = string
  default     = "ansible-control"
}

variable "managed_node_names" {
  description = "Name tags for managed nodes"
  type        = list(string)
  default     = ["managed-node-1", "managed-node-2"]
}
