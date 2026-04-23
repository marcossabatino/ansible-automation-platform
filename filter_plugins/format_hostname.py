#!/usr/bin/python
# Custom Ansible filter plugin for hostname formatting
# Demonstrates filter_plugins extensibility

class FilterModule(object):
    """Custom filters for Ansible"""

    def filters(self):
        return {
            'format_hostname': self.format_hostname,
            'extract_domain': self.extract_domain,
        }

    def format_hostname(self, hostname, format_type='uppercase'):
        """
        Format hostname according to specified format.

        Args:
            hostname: The hostname to format
            format_type: Format type - 'uppercase', 'lowercase', 'capitalize', 'reverse'

        Returns:
            Formatted hostname string
        """
        if not isinstance(hostname, str):
            return hostname

        if format_type == 'uppercase':
            return hostname.upper()
        elif format_type == 'lowercase':
            return hostname.lower()
        elif format_type == 'capitalize':
            return hostname.capitalize()
        elif format_type == 'reverse':
            return hostname[::-1]
        else:
            return hostname

    def extract_domain(self, hostname):
        """
        Extract domain from FQDN hostname.

        Args:
            hostname: The FQDN hostname

        Returns:
            Domain part of hostname
        """
        if not isinstance(hostname, str):
            return hostname

        if '.' in hostname:
            return hostname.split('.', 1)[1]
        return hostname
