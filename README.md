# Cyber Ranges

This repo contains cyber ranges and base image builds for Ludus and VMware.

## Repo Layout

| Path | Contents |
| --- | --- |
| [`ad/`](ad/) | Ranges, Ludus configs, and provider-specific inventories |
| [`ansible/`](ansible/) | Shared playbooks, roles, and inventory defaults |
| [`packer/ludus/`](packer/ludus/) | Base VM templates for Ludus on Proxmox |
| [`packer/vmware/`](packer/vmware/) | Standalone VMware base image builds |

Range notes: [NHA](ad/NHA/README.md), [PUPPET](ad/PUPPET/README.md), [DRACARYS](ad/DRACARYS/README.md), and [EXAMPLE](ad/EXAMPLE/README.md).

## Ludus (Proxmox)

### Build base VM templates

Ludus builds and registers templates in Proxmox. Check `ludus templates list` before building to see what's already available. Register a custom template with `ludus templates add -d`; then use the exact name from the list with `ludus templates build -n`. For example, to register the Ubuntu base template from the repo root:

```sh
ludus templates add -d packer/ludus/UBUNTU24
ludus templates list
ludus templates build -n TEMPLATE_NAME
ludus templates status
```

Custom template sources: [Ubuntu 24.04](packer/ludus/UBUNTU24/) and [Windows Server 2025](packer/ludus/WINSRV2025/).

### Range deployment

Ludus uses a range YAML to define the VMs and networks and clone the named templates. The per-range definitions are under `ad/<RANGE>/providers/ludus/config.yml`. Before staging VMs, check that the referenced templates are built and the range networking is isolated.

First create a new user for the range.

```bash
ludus users add -i LAB -n LABUSER --url https://127.0.0.1:8081
```

Set the active lab config and deploy the lab.

```bash
ludus range config set -f ad/EXAMPLE/providers/ludus/config.yml --user LAB
ludus range deploy --user LAB
ludus range status --user LAB
```

## Ansible provisioning

Use a dedicated Python virtual environment. The lock pins Ansible 15.1.0 / ansible-core 2.22.1 together with its bundled Galaxy collections.

```sh
python3.13 -m venv ansible-venv
. ansible-venv/bin/activate
python -m pip install -r ansible/requirements.lock
python -m pip check
ansible --version
```

Pass the first three IPv4 octets of your guest subnet as the Ansible variable `ip_range` (for example, `10.1.10`).

```sh
cd ansible
ansible-playbook -i ../ad/EXAMPLE/data/inventory -i ../ad/EXAMPLE/providers/vmware/inventory -i globalsettings.ini main.yml -e ip_range=10.1.10
```

The controller must have network access to the range subnet (for example through Ludus WireGuard).

### Custom template credentials

For custom templates, override the individual hosts in a local inventory file. For example:

```yaml
all:
  hosts:
    dc01:
      ansible_user: YOUR_TEMPLATE_USER
      ansible_password: YOUR_LOCAL_PASSWORD
    ubuntu01:
      ansible_user: YOUR_SSH_USER
      ansible_password: YOUR_LOCAL_PASSWORD
      ansible_become_password: YOUR_LOCAL_SUDO_PASSWORD
```

Include only hosts that exist in the chosen provider inventory and pass the file with `-i inventory.local.yml` (this file affects Ansible only, but must match the credentials Ludus uses during deployment).

## VMware

### Build base images with Packer

Run Packer on a host with VMware. For example, build the Ubuntu image from the repo root:

```sh
cd packer/vmware/UBUNTU24
packer init .
packer validate .
packer build .
```

Supply local overrides as needed. If you use a local variable file, pass `-var-file=local.pkrvars.hcl` to both `packer validate` and `packer build`.

Image sources: [Ubuntu 24.04](packer/vmware/UBUNTU24/), [Windows Server 2025](packer/vmware/WINSRV2025/), and [Windows 11 25H2](packer/vmware/WIN11_25H2/).

### Stage the range VMs

Packer builds a base image, not a VMware range. Open the generated VM and clone it for each guest you need. Attach the clones to an isolated lab network and verify their addresses against `ad/<RANGE>/providers/vmware/inventory`. That inventory describes the VMware guest configuration for Ansible.

```bash
cd ansible
ansible-playbook -i ../ad/EXAMPLE/data/inventory -i ../ad/EXAMPLE/providers/vmware/inventory -i globalsettings.ini main.yml -e ip_range=10.1.10
```
