# EXAMPLE

This is an example template for creating labs with ansible (Domain Controller + Workstation).

## Ansible Provisioning

For a custom image, use a [local provider inventory override](../../README.md#custom-template-credentials) rather than editing the tracked credentials.

Use the locked controller from the [Ansible provisioning](../../README.md#ansible-provisioning) section, then run:

```bash
cd ansible
ansible-playbook -i ../ad/EXAMPLE/data/inventory -i ../ad/EXAMPLE/providers/vmware/inventory -i globalsettings.ini main.yml -e ip_range=10.1.10
```

## Logging

The example inventory enables local Windows auditing on `dc01`. See the [logging guide](../../docs/range-logging.md).

> [!note]
> Windows forwarding is opt-in. The logging playbook installs the pinned official Fluent Bit build when forwarding is enabled.
