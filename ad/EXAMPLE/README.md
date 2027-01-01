# EXAMPLE

This example has a Windows domain controller (`dc01`, `.100`) and an Ubuntu guest (`ubuntu01`, `.101`) on both Ludus and VMware.

## Ansible Provisioning

Use the locked controller from the [Ansible provisioning](../../README.md#ansible-provisioning) section. For Ludus, run:

```bash
cd ansible
ansible-playbook -i ../ad/EXAMPLE/data/inventory -i ../ad/EXAMPLE/providers/ludus/inventory -i globalsettings.ini main.yml -e ip_range=10.1.10
```

## Logging

The example inventory enables local auditing on `dc01` and `ubuntu01`. See the [logging guide](../../docs/range-logging.md).

> [!note]
> Forwarding is opt-in. On Windows, the logging playbook installs the pinned official Fluent Bit build when forwarding is enabled.
