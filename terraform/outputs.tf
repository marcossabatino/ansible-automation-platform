output "control_node_public_ip" {
  description = "Public IP of the Ansible control node"
  value       = aws_instance.control.public_ip
}

output "control_node_private_ip" {
  description = "Private IP of the Ansible control node"
  value       = aws_instance.control.private_ip
}

output "managed_nodes_public_ips" {
  description = "Public IPs of managed nodes"
  value       = aws_instance.managed[*].public_ip
}

output "managed_nodes_private_ips" {
  description = "Private IPs of managed nodes"
  value       = aws_instance.managed[*].private_ip
}

output "ssh_command_to_control" {
  description = "SSH command to access the control node"
  value       = "ssh -i .ssh/ansible-automation-platform ec2-user@${aws_instance.control.public_ip}"
}

output "ansible_inventory" {
  description = "Ansible inventory content for managed nodes"
  value = <<-EOT
[webservers]
${join("\n", [for idx, ip in aws_instance.managed[*].private_ip : "${aws_instance.managed[idx].private_ip} ansible_host=${aws_instance.managed[idx].public_ip}"])}

[all:vars]
ansible_user=ec2-user
ansible_ssh_private_key_file=~/.ssh/ansible-automation-platform
  EOT
}

output "managed_nodes_http_urls" {
  description = "HTTP URLs for accessing managed nodes (for validation)"
  value       = [for ip in aws_instance.managed[*].public_ip : "http://${ip}"]
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "subnet_id" {
  description = "Subnet ID"
  value       = aws_subnet.main.id
}
