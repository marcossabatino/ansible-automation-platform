# Ansible Automation Platform

A comprehensive, production-ready framework for infrastructure automation using Ansible, Terraform, and AWS. This platform demonstrates best practices for modular playbooks, multi-environment support, and resilient automation.

## Table of Contents

- [Quick Start](#quick-start)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Project Structure](#project-structure)
- [Setup and Execution](#setup-and-execution)
- [Validation](#validation)
- [Features](#features)
- [Troubleshooting](#troubleshooting)
- [Cleanup](#cleanup)

---

## Quick Start

### Summary of Steps

1. **Prerequisites**: AWS account, Terraform, Ansible, SSH key generation
2. **Provision Infrastructure**: `terraform init && terraform apply` (3 EC2 instances in AWS)
3. **Configure Ansible**: Generate inventory from Terraform outputs
4. **Deploy**: `ansible-playbook playbooks/deploy.yml` (installs Nginx + app)
5. **Validate**: `ansible-playbook playbooks/validate.yml` (verifies deployment)

**Estimated time**: 10-15 minutes  
**Estimated cost**: ~$0.04/hour for test infrastructure

---

## Architecture

### Topology

```
                    ┌─────────────────────────────┐
                    │   Your Local Machine        │
                    │  - Terraform CLI            │
                    │  - Ansible Control          │
                    │  - SSH Key                  │
                    └──────────────┬──────────────┘
                                   │
                    ┌──────────────┴──────────────┐
                    │        AWS VPC              │
                    │    (10.0.0.0/16)            │
                    │                             │
    ┌───────────────┼──────────────┬──────────────┼────────────┐
    │               │              │              │            │
    │  Subnet       │   IGW        │ Control      │  Managed   │
    │  (10.0.1.0)   │ (Internet)   │  Node        │  Nodes ×2  │
    │               │              │ (t3.micro)   │ (t3.micro) │
    └───────────────┴──────────────┴──────────────┴────────────┘
```

### Components

| Component | Purpose | Technology |
|-----------|---------|-----------|
| Infrastructure | Provision cloud resources | Terraform + AWS |
| Configuration Management | Automate setup and deployment | Ansible + Roles |
| Web Server | Serve static application | Nginx |
| Application | Test deployment target | Static HTML |

---

## Prerequisites

### Required Tools

- **Terraform** (>= 1.0)
  ```bash
  terraform --version  # Should output v1.x.x or higher
  ```

- **Ansible** (>= 2.10)
  ```bash
  ansible --version   # Should output ansible 2.10 or higher
  ```

- **AWS CLI** (>= 2.0)
  ```bash
  aws --version       # Should output aws-cli/2.x.x or higher
  ```

- **SSH Client**
  ```bash
  ssh -V              # Should output OpenSSH version
  ```

### AWS Credentials

Configure AWS credentials using one of these methods:

1. **AWS CLI credentials file** (recommended):
   ```bash
   aws configure
   # Enter your AWS Access Key ID, Secret Access Key, and default region
   ```

2. **Environment variables**:
   ```bash
   export AWS_ACCESS_KEY_ID="your_key_id"
   export AWS_SECRET_ACCESS_KEY="your_secret_key"
   export AWS_REGION="us-east-2"
   ```

3. **IAM Role** (if running on an EC2 instance)

### Permissions Required

Your AWS account needs these permissions:
- EC2: CreateInstance, DeleteInstance, DescribeInstances, DescribeSecurityGroups
- VPC: CreateVpc, CreateSubnet, CreateSecurityGroup, CreateInternetGateway
- Key Pairs: ImportKeyPair, DeleteKeyPair

---

## Project Structure

```
ansible-automation-platform/
├── terraform/                          # Infrastructure as Code
│   ├── main.tf                         # VPC, EC2, networking
│   ├── security_groups.tf              # Firewall rules
│   ├── variables.tf                    # Input variables
│   ├── outputs.tf                      # Output values (IPs, commands)
│   └── user_data/
│       └── control_node_setup.sh       # EC2 initialization script
│
├── ansible.cfg                         # Ansible configuration
│
├── inventories/
│   ├── dev/                            # Development environment
│   │   ├── hosts.ini                   # Managed nodes (auto-generated)
│   │   └── group_vars/
│   │       └── all.yml                 # Global variables
│   └── prod/                           # Production (future)
│
├── group_vars/
│   └── all.yml                         # Global configuration
│
├── host_vars/                          # Host-specific variables
│
├── roles/
│   ├── nginx/                          # Web server role
│   │   ├── tasks/main.yml              # Installation tasks
│   │   ├── handlers/main.yml           # Service handlers
│   │   ├── templates/nginx.conf.j2     # Configuration template
│   │   └── defaults/main.yml           # Default variables
│   │
│   └── app/                            # Application role
│       ├── tasks/main.yml              # Deployment tasks
│       ├── handlers/main.yml           # Handlers
│       ├── files/index.html            # Static content
│       └── defaults/main.yml           # Default variables
│
├── library/
│   └── check_service.py                # Custom module (example)
│
├── filter_plugins/
│   └── format_hostname.py              # Custom filter (example)
│
├── playbooks/
│   ├── deploy.yml                      # Main deployment playbook
│   └── validate.yml                    # Validation playbook
│
└── README.md                           # This file
```

---

## Setup and Execution

### Step 1: Clone or Navigate to Project Directory

```bash
cd ansible-automation-platform
```

### Step 2: Generate SSH Key with a Descriptive Name

Create a named SSH key specifically for this Ansible automation platform. **Do not use default names** (id_rsa, id_ed25519) to avoid conflicts with other SSH keys.

```bash
mkdir -p .ssh

# Create a named key for this project (do NOT use default names)
ssh-keygen -t ed25519 -f .ssh/ansible-automation-platform -N "" -C "ansible@automation-platform"

# Set correct permissions
chmod 600 .ssh/ansible-automation-platform
chmod 644 .ssh/ansible-automation-platform.pub
```

**Expected output**:
```
Generating public/private ed25519 key pair.
Your identification has been saved in .ssh/ansible-automation-platform
Your public key has been saved in .ssh/ansible-automation-platform.pub
The key fingerprint is:
SHA256:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx ansible@automation-platform
```

**Verify the keys were created**:
```bash
ls -la .ssh/ansible-automation-platform*
# Should show:
# -rw------- ansible-automation-platform
# -rw-r--r-- ansible-automation-platform.pub
```

**Why use a named key?**
- Avoids conflicts with default SSH keys (id_rsa, id_ed25519)
- Makes it clear which key is for this project
- Allows managing multiple SSH keys for different purposes
- Better security organization

### Step 3: Configure AWS Credentials

```bash
aws configure
```

**Interactive prompts**:
```
AWS Access Key ID [None]: YOUR_ACCESS_KEY_ID
AWS Secret Access Key [None]: YOUR_SECRET_KEY
Default region name [None]: us-east-2
Default output format [None]: json
```

### Step 4: (Optional) Update Allowed CIDR

Modify `terraform/variables.tf` to restrict SSH access to your IP:

```bash
# Find your public IP
curl https://ifconfig.me

# Edit terraform/variables.tf
# Change line:
# default     = "0.0.0.0/0"
# To:
# default     = "YOUR_PUBLIC_IP/32"
```

### Step 5: Initialize Terraform

```bash
cd terraform
terraform init
```

**Expected output**:
```
Initializing the backend...
Initializing modules...
Initializing provider plugins...
Terraform has been successfully initialized!
```

### Step 6: Validate Infrastructure Plan

```bash
terraform plan
```

**Expected output**:
```
Plan: 17 to add, 0 to change, 0 to destroy.
```

**Resources created**:
- 1 VPC
- 1 Subnet
- 1 Internet Gateway
- 1 Route Table
- 2 Security Groups
- 1 Key Pair
- 3 EC2 Instances (1 control + 2 managed)

### Step 7: Provision Infrastructure

```bash
terraform apply
```

When prompted, type `yes` to confirm.

**Expected output**:
```
Apply complete! Resources have been created.

Outputs:
control_node_public_ip = "XX.XX.XX.XX"
managed_nodes_public_ips = [
  "XX.XX.XX.XX",
  "XX.XX.XX.XX",
]
```

**Estimated time**: 5-8 minutes

### Step 8: Generate Ansible Inventory

```bash
cd ..
terraform output -raw ansible_inventory > inventories/dev/hosts.ini
```

**Verification**:
```bash
cat inventories/dev/hosts.ini
```

Expected output:
```ini
[webservers]
10.0.1.100 ansible_host=XX.XX.XX.XX
10.0.1.101 ansible_host=XX.XX.XX.XX

[all:vars]
ansible_user=ec2-user
ansible_ssh_private_key_file=~/.ssh/ansible-automation-platform
```

### Step 9: Verify SSH Key Location

The SSH key you created in Step 2 should be in the correct location:

```bash
# Verify the key exists and has correct permissions
ls -la ~/.ssh/ansible-automation-platform

# Expected output:
# -rw------- 1 user user 387 Date Time ~/.ssh/ansible-automation-platform
```

**Important**: The Terraform script will use the public key from Step 2. Make sure the key pair exists:
```bash
ls -la ~/.ssh/ansible-automation-platform*

# Should show both:
# -rw------- ansible-automation-platform    (private key)
# -rw-r--r-- ansible-automation-platform.pub (public key)
```

### Step 10: Test Ansible Connectivity

```bash
ansible all -m ping
```

**Expected output**:
```
10.0.1.100 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
10.0.1.101 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
```

If connectivity fails:
- Check security group rules allow SSH from your IP
- Wait 30 seconds for EC2 instances to fully initialize
- Verify inventory file contains correct IPs

### Step 11: Deploy Application

```bash
ansible-playbook playbooks/deploy.yml
```

**Expected output**:
```
PLAY [Deploy Web Application Stack] ****

TASK [Display deployment information] **
ok: [10.0.1.100] => {
  "msg": "Starting deployment on host: 10.0.1.100..."
}

TASK [nginx : Install nginx package] **
changed: [10.0.1.100]

TASK [nginx : Create nginx configuration] **
changed: [10.0.1.100]

TASK [app : Create application directory] **
changed: [10.0.1.100]

TASK [app : Deploy application files] **
changed: [10.0.1.100]

PLAY RECAP *****
10.0.1.100 : ok=15 changed=8 unreachable=0 failed=0
10.0.1.101 : ok=15 changed=8 unreachable=0 failed=0
```

**Estimated time**: 2-3 minutes

### Step 12: Verify Deployment

Access the application in your browser:

```bash
# Get IP addresses
terraform output managed_nodes_public_ips
```

Then open in browser: `http://XX.XX.XX.XX` (use one of the public IPs)

**Expected result**: You should see the "Ansible Automation Platform - Test Application" page.

---

## Validation

### Automated Validation Playbook

```bash
ansible-playbook playbooks/validate.yml
```

**Expected output**:
```
TASK [Validate nginx service] **
ok: [10.0.1.100]

TASK [Verify nginx is active] **
ok: [10.0.1.100]

TASK [Test HTTP endpoint] **
ok: [10.0.1.100]

TASK [Verify response content] **
ok: [10.0.1.100]

TASK [Validate health check endpoint] **
ok: [10.0.1.100]

TASK [Display validation results] **
ok: [10.0.1.100] => {
  "msg": "✓ Validation Summary for 10.0.1.100\n\nNginx Status: active\nHTTP Status: 200\nHealth Check: 200\n..."
}
```

### Manual Validation

#### 1. Test HTTP Connectivity

```bash
# Get one of the managed node IPs
MANAGED_IP=$(terraform output -raw managed_nodes_public_ips | jq -r '.[0]')
curl http://$MANAGED_IP
```

**Expected output**: HTML page with success message

#### 2. Check Nginx Configuration

```bash
# SSH into control node
ssh -i ~/.ssh/ansible-automation-platform ec2-user@$(terraform output -raw control_node_public_ip)

# From control node, check nginx on managed nodes
ansible all -m shell -a "nginx -t"
```

**Expected output**:
```
10.0.1.100 | SUCCESS | rc=0 >>
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

#### 3. Test Selective Deployment (Tags)

Deploy only the nginx role:
```bash
ansible-playbook playbooks/deploy.yml --tags nginx
```

Deploy only the app role:
```bash
ansible-playbook playbooks/deploy.yml --tags app
```

**Expected output**: Tasks tagged with specified role should run

#### 4. Test Idempotency

Re-run the deployment - should show 0 changes:
```bash
ansible-playbook playbooks/deploy.yml
```

Look for:
```
PLAY RECAP *****
10.0.1.100 : ok=15 changed=0 unreachable=0 failed=0
10.0.1.101 : ok=15 changed=0 unreachable=0 failed=0
```

#### 5. Test Health Check Endpoint

```bash
MANAGED_IP=$(terraform output -raw managed_nodes_public_ips | jq -r '.[0]')
curl http://$MANAGED_IP/health
```

**Expected output**: `healthy`

#### 6. View Ansible Logs

```bash
# Enable verbose output
ansible-playbook playbooks/deploy.yml -v

# Enable debug output
ansible-playbook playbooks/deploy.yml -vvv
```

#### 7. Test Failure Recovery

Simulate a failure and verify rescue blocks:

```bash
# SSH into a managed node
ssh -i ~/.ssh/ansible-automation-platform ec2-user@$(terraform output -raw managed_nodes_public_ips | jq -r '.[0]')

# Stop nginx
sudo systemctl stop nginx

# Exit and re-run deployment
exit
ansible-playbook playbooks/deploy.yml
```

**Expected result**: Playbook should detect failure and re-start nginx

---

## Features

### 1. Modular Roles

**nginx role**:
- Installs and configures Nginx from templates
- Manages handlers for service control
- Supports configuration versioning

**app role**:
- Deploys static HTML application
- Manages file permissions and ownership
- Includes file deployment and verification

### 2. Multi-Environment Support

```bash
# Deploy to development
ansible-playbook playbooks/deploy.yml -i inventories/dev/hosts.ini

# Deploy to production (when configured)
ansible-playbook playbooks/deploy.yml -i inventories/prod/hosts.ini
```

### 3. Selective Execution with Tags

```bash
# Deploy all roles
ansible-playbook playbooks/deploy.yml

# Deploy only nginx
ansible-playbook playbooks/deploy.yml --tags nginx

# Skip app deployment
ansible-playbook playbooks/deploy.yml --skip-tags app

# List available tags
ansible-playbook playbooks/deploy.yml --list-tags
```

### 4. Resilience and Error Handling

**Block/Rescue/Always patterns**:
```yaml
- name: Task with error handling
  block:
    - name: Main task
      ...
  rescue:
    - name: Fallback action
      ...
  always:
    - name: Cleanup
      ...
```

**Retry logic**:
```yaml
- name: Fetch with retry
  uri:
    ...
  retries: 3
  delay: 2
```

**Fail-fast control**:
```yaml
max_fail_percentage: 0  # Fail immediately on first error
serial: 1               # Deploy one host at a time
```

### 5. Custom Extensions

**Custom Module** (`library/check_service.py`):
```yaml
- name: Check if nginx is active
  check_service:
    name: nginx
    state: running
```

**Custom Filter** (`filter_plugins/format_hostname.py`):
```yaml
- name: Format hostname
  debug:
    msg: "{{ inventory_hostname | format_hostname('uppercase') }}"
```

### 6. Logging and Observability

Enable detailed logging:
```bash
# Enable Ansible logging
export ANSIBLE_LOG_PATH=ansible.log
ansible-playbook playbooks/deploy.yml
```

View logs:
```bash
tail -f ansible.log
```

---

## Troubleshooting

### Common Issues and Solutions

#### 1. Terraform Apply Fails with "Resource Limit"

**Problem**: AWS account has reached resource limits

**Solution**:
```bash
# Check current limits
aws ec2 describe-account-attributes \
  --attribute-names supported-platforms

# Destroy resources if needed
terraform destroy
```

#### 2. Ansible Connection Timeout

**Problem**: `"Failed to connect to the host via ssh: Connection timed out"`

**Solution**:
```bash
# 1. Wait for EC2 instances to initialize (30-60 seconds)
sleep 60

# 2. Verify security group allows SSH
aws ec2 describe-security-groups \
  --filters Name=group-name,Values=ansible-*

# 3. Verify SSH key permissions
ls -l ~/.ssh/ansible-automation-platform  # Should show -rw------- (600)

# 4. Test SSH connectivity directly
ssh -i ~/.ssh/ansible-automation-platform ec2-user@<public_ip> echo "Success"
```

#### 3. Nginx Installation Fails

**Problem**: `"Package nginx not found"`

**Solution**:
```bash
# Verify managed nodes have internet access
ansible all -m shell -a "curl https://ifconfig.me"

# Check dnf package cache
ansible all -m shell -a "dnf makecache"

# Manually update and retry
ansible-playbook playbooks/deploy.yml -v
```

#### 4. Inventory File Not Found

**Problem**: `"ERROR! Unable to parse inventory..."`

**Solution**:
```bash
# Verify inventory file exists
ls -la inventories/dev/hosts.ini

# Regenerate from Terraform outputs
terraform output -raw ansible_inventory > inventories/dev/hosts.ini

# Validate inventory
ansible-inventory -i inventories/dev/hosts.ini --list
```

#### 5. Permission Denied for SSH Key

**Problem**: `"Permission denied (publickey)"`

**Solution**:
```bash
# Fix SSH key permissions
chmod 600 ~/.ssh/ansible-automation-platform

# Verify key was created correctly
ssh-keygen -l -f ~/.ssh/ansible-automation-platform.pub

# Verify the key is in the correct location with correct permissions
ls -la ~/.ssh/ansible-automation-platform*
# Should show:
# -rw------- ansible-automation-platform (private key)
# -rw-r--r-- ansible-automation-platform.pub (public key)
```

#### 6. Application Not Responding

**Problem**: HTTP 500 or connection refused

**Solution**:
```bash
# Check if nginx is running
ansible all -m service -a "name=nginx state=started"

# Check nginx logs
ansible all -m shell -a "sudo tail -20 /var/log/nginx/error.log"

# Verify app files exist
ansible all -m shell -a "ls -la /var/www/app/"

# Test locally from control node
ssh -i ~/.ssh/ansible-automation-platform ec2-user@<control_ip>
curl http://10.0.1.100  # from control node
```

#### 7. Idempotency Test Shows Changes

**Problem**: Re-running playbook shows `changed=3` when should be 0

**Solution**:
```bash
# Check for handlers that trigger unnecessarily
ansible-playbook playbooks/deploy.yml -vv | grep -i handler

# Verify templates are stable
ansible all -m template -a "src=roles/nginx/templates/nginx.conf.j2 dest=/tmp/test.conf"

# Check for non-deterministic content
ansible all -m shell -a "cat /etc/nginx/nginx.conf | md5sum"
```

### Debug Mode

Enable maximum verbosity:
```bash
# Very verbose output
ansible-playbook playbooks/deploy.yml -vvv

# Enable debug module
ansible-playbook playbooks/deploy.yml --extra-vars "debug=true"

# Dry-run (check mode)
ansible-playbook playbooks/deploy.yml --check
```

### Check Mode (Dry-Run)

See what would change without making changes:
```bash
ansible-playbook playbooks/deploy.yml --check
```

Expected output: Shows all tasks that WOULD run but doesn't execute them

---

## Cleanup

### Complete Cleanup (Destroy All AWS Resources)

```bash
cd terraform
terraform destroy
```

When prompted, type `yes` to confirm deletion.

**Expected output**:
```
Destroy complete! Resources destroyed.
```

**Warning**: This is irreversible. All EC2 instances, VPC, and security groups will be deleted.

### Partial Cleanup

Keep infrastructure, remove only Ansible artifacts:
```bash
# Remove generated inventory
rm inventories/dev/hosts.ini

# Remove Ansible logs
rm ansible.log ansible-runner-*.log

# Clear fact cache (if enabled)
rm -rf /tmp/ansible_cache
```

### Cost Estimation

**Infrastructure cost** (t3.micro instances, us-east-2):
- 1 control node: ~$0.0116/hour
- 2 managed nodes: ~$0.0232/hour
- **Total**: ~$0.0348/hour (~$0.84/day, ~$25/month)

**To minimize costs**:
- Run terraform destroy when not in use
- Set auto-shutdown in production AWS account
- Use AWS Free Tier eligible instance types (t3.micro)

---

## Advanced Topics

### Custom Module Development

Add your own modules in `library/`:
```python
# library/my_module.py
from ansible.module_utils.basic import AnsibleModule

def run_module():
    module_args = dict(
        name=dict(type='str', required=True),
    )
    module = AnsibleModule(argument_spec=module_args)
    module.exit_json(changed=False, result="success")

if __name__ == '__main__':
    run_module()
```

Usage in playbooks:
```yaml
- name: Use custom module
  my_module:
    name: "test"
```

### Custom Filter Development

Add filters in `filter_plugins/`:
```python
# filter_plugins/my_filter.py
class FilterModule(object):
    def filters(self):
        return {
            'my_filter': self.my_filter,
        }
    
    def my_filter(self, data):
        return data.upper()
```

Usage in playbooks:
```yaml
- debug:
    msg: "{{ 'hello' | my_filter }}"  # Output: HELLO
```

### Dynamic Inventory

To use dynamic inventory from AWS:
```bash
# Use AWS EC2 plugin
ansible-inventory -i inventory_aws_ec2.yml --list
```

### Vault Encryption

Encrypt sensitive variables:
```bash
# Create encrypted file
ansible-vault create inventories/dev/vault.yml

# Use in playbooks
ansible-playbook playbooks/deploy.yml --ask-vault-pass
```

---

## Support and Documentation

- **Ansible Documentation**: https://docs.ansible.com/
- **Terraform Documentation**: https://www.terraform.io/docs
- **AWS CLI Documentation**: https://docs.aws.amazon.com/cli/

## License

This project is provided as-is for educational and demonstration purposes.

---

**Last Updated**: 2026-04-22  
**Version**: 1.0  
**Status**: Production-Ready
