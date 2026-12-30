# EXAMPLE

This is an example template for creating labs with ansible (Domain Controller + Workstation).

## Ansible Provisioning

Use the locked controller from the [Ansible provisioning](../README.md#ansible-provisioning) section, then run:

```bash
cd ansible
ansible-playbook -i ../ad/EXAMPLE/data/inventory -i ../ad/EXAMPLE/providers/vmware/inventory -i ../globalsettings.ini main.yml
```
