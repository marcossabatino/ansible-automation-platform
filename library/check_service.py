#!/usr/bin/python
# Custom Ansible module to check service status
# Demonstrates platform extensibility

from ansible.module_utils.basic import AnsibleModule
import subprocess

def run_module():
    # Define module arguments
    module_args = dict(
        name=dict(type='str', required=True),
        state=dict(type='str', required=False, default='running', choices=['running', 'stopped', 'enabled', 'disabled'])
    )

    result = dict(
        changed=False,
        status='',
        message=''
    )

    module = AnsibleModule(
        argument_spec=module_args,
        supports_check_mode=True
    )

    service_name = module.params['name']
    required_state = module.params['state']

    try:
        # Check if service is active
        if required_state in ['running', 'enabled']:
            cmd = ['systemctl', 'is-active', service_name]
            output = subprocess.run(cmd, capture_output=True, text=True)
            status = output.stdout.strip()

            if status == 'active':
                result['status'] = 'active'
                result['message'] = f"Service {service_name} is active"
            else:
                result['status'] = 'inactive'
                result['message'] = f"Service {service_name} is not active"
                module.fail_json(msg=result['message'], **result)

        elif required_state == 'stopped':
            cmd = ['systemctl', 'is-active', service_name]
            output = subprocess.run(cmd, capture_output=True, text=True)
            status = output.stdout.strip()

            if status != 'active':
                result['status'] = 'stopped'
                result['message'] = f"Service {service_name} is stopped"
            else:
                result['status'] = 'running'
                result['message'] = f"Service {service_name} is still running"
                module.fail_json(msg=result['message'], **result)

        module.exit_json(**result)

    except Exception as e:
        module.fail_json(msg=f"Error checking service {service_name}: {str(e)}", **result)

if __name__ == '__main__':
    run_module()
