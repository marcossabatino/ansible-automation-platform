#!/bin/bash
# Control Node Initialization Script
# Installs Ansible and configures SSH access to managed nodes

set -e

echo "=== Updating system packages ==="
dnf update -y

echo "=== Installing Ansible and dependencies ==="
dnf install -y \
  ansible-core \
  python3-pip \
  git \
  openssh-clients

echo "=== Creating .ssh directory ==="
mkdir -p /home/ec2-user/.ssh
chmod 700 /home/ec2-user/.ssh
chown ec2-user:ec2-user /home/ec2-user/.ssh

echo "=== Control node setup complete ==="
echo "Ansible version:"
ansible --version
