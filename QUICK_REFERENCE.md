# Quick Reference - Ansible Automation Platform

## Essential Commands

### Terraform Operations

```bash
# Initialize
cd terraform && terraform init

# Plan infrastructure
terraform plan

# Create infrastructure (takes ~8 minutes)
terraform apply

# Get outputs
terraform output -raw ansible_inventory > ../inventories/dev/hosts.ini
terraform output -raw control_node_public_ip
terraform output -raw managed_nodes_public_ips

# Destroy infrastructure (cleanup)
terraform destroy
```

### Ansible Setup

```bash
# Copy SSH key
mkdir -p ~/.ssh
cp terraform/.ssh/ansible-automation-platform ~/.ssh/
chmod 600 ~/.ssh/ansible-automation-platform

# Test connectivity
ansible all -m ping

# Verify inventory
ansible-inventory -i inventories/dev/hosts.ini --list
```

### Deployment & Validation

```bash
# Deploy application
ansible-playbook playbooks/deploy.yml

# Validate deployment
ansible-playbook playbooks/validate.yml

# Deploy only nginx
ansible-playbook playbooks/deploy.yml --tags nginx

# Deploy only app
ansible-playbook playbooks/deploy.yml --tags app

# Dry-run (check mode)
ansible-playbook playbooks/deploy.yml --check

# Verbose output
ansible-playbook playbooks/deploy.yml -vvv
```

### Troubleshooting

```bash
# View Ansible logs
tail -f ansible.log

# SSH to control node
ssh -i ~/.ssh/ansible-automation-platform ec2-user@<control-ip>

# Test from control node
ansible all -m shell -a "curl http://localhost/"

# Check service status
ansible all -m service -a "name=nginx state=started"

# View nginx logs
ansible all -m shell -a "sudo tail -20 /var/log/nginx/error.log"

# Test idempotency
ansible-playbook playbooks/deploy.yml
# Re-run immediately - should show 0 changed
```

---

## File Locations

| Purpose | Path |
|---------|------|
| Terraform config | `terraform/main.tf` |
| Ansible config | `ansible.cfg` |
| Dev inventory | `inventories/dev/hosts.ini` (auto-generated) |
| Nginx role | `roles/nginx/` |
| App role | `roles/app/` |
| Deploy playbook | `playbooks/deploy.yml` |
| Validate playbook | `playbooks/validate.yml` |
| SSH key | `terraform/.ssh/ansible-automation-platform` |
| Full guide | `README.md` |

---

## Execution Timeline

| Phase | Time | Action |
|-------|------|--------|
| Setup | 5 min | Install tools, configure AWS |
| Terraform | 8 min | `terraform apply` |
| Inventory | 1 min | Generate hosts.ini |
| Deploy | 4 min | `ansible-playbook deploy.yml` |
| Validate | 2 min | `ansible-playbook validate.yml` |
| Access | 1 min | Open browser to managed node IP |
| **Total** | **~25 min** | From zero to deployed |

---

## URLs

After deployment, access the application:

```
http://<managed-node-public-ip>/          # Main page
http://<managed-node-public-ip>/health    # Health check
```

Get IPs:
```bash
terraform output -raw managed_nodes_public_ips
```

---

## Environment Variables

```bash
export AWS_REGION=us-east-2
export ANSIBLE_INVENTORY=inventories/dev/hosts.ini
export ANSIBLE_LOG_PATH=ansible.log
```

---

## Common Issues

| Issue | Solution |
|-------|----------|
| Terraform not found | Install Terraform: https://www.terraform.io/downloads |
| Ansible not found | Install Ansible: `pip install ansible` |
| AWS credentials error | Run: `aws configure` |
| Connection timeout | Wait 60 seconds for EC2 startup |
| Nginx not found | Manually run: `ansible all -m dnf -a "name=nginx state=present"` |
| HTTP 503 | Check: `ansible all -m service -a "name=nginx state=started"` |
| SSH key permission | Run: `chmod 600 ~/.ssh/ansible-automation-platform` |

---

## Architecture at a Glance

```
Your Machine
├─ terraform/ (provision)
├─ ansible.cfg (config)
└─ inventories/
   └─ dev/hosts.ini (generated)
   
AWS VPC (10.0.0.0/16)
├─ Control Node (t3.micro)
│  └─ Ansible installed
├─ Managed Node 1 (t3.micro)
│  ├─ Nginx (port 80)
│  └─ App (index.html)
└─ Managed Node 2 (t3.micro)
   ├─ Nginx (port 80)
   └─ App (index.html)
```

---

## Validation Checklist

- [ ] Terraform initialized
- [ ] AWS credentials configured
- [ ] SSH key generated
- [ ] `terraform apply` successful
- [ ] Inventory generated
- [ ] Ansible ping successful
- [ ] `deploy.yml` completed (changed ≥ 1)
- [ ] `validate.yml` passed (failed = 0)
- [ ] Browser shows application
- [ ] Health endpoint returns 200
- [ ] Idempotency test passes (changed = 0)
- [ ] Application displays "Deployment Status: ACTIVE"

---

## Cost Tracking

```bash
# Estimated hourly cost
# 3 × t3.micro = ~$0.035/hour
# = ~$0.84/day
# = ~$25/month

# Always run: terraform destroy when done
```

---

## Pro Tips

1. **Save outputs**: `terraform output > tf.output` for reference
2. **Auto-inventory**: `terraform output -raw ansible_inventory > inventories/dev/hosts.ini`
3. **Parallel execution**: Remove `serial: 1` from deploy.yml for faster deployment
4. **Detailed logs**: `export ANSIBLE_DEBUG=True`
5. **Syntax check**: `ansible-playbook --syntax-check playbooks/deploy.yml`
6. **Dry-run**: Always use `--check` before real deployment
7. **Vault secrets**: Use `ansible-vault` for sensitive data in production
8. **Performance**: Enable fact caching in ansible.cfg for large inventories

---

## Next Steps

1. Read `README.md` - Full documentation
2. Review `IMPLEMENTATION_SUMMARY.md` - What's implemented
3. Check `ansible.cfg` - Review Ansible settings
4. Examine `terraform/main.tf` - Understand infrastructure
5. Inspect `roles/nginx/tasks/main.yml` - Learn Ansible patterns
6. Start: `cd terraform && terraform init`

---

**Last Updated**: 2026-04-22  
**Status**: Ready for deployment
