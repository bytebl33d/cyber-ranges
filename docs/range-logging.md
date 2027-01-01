# Range logging

## Log collection

To add logging in a lab, add the host to the logging group in `ad/<LAB>/data/inventory`.

```ini
[logging_local]
dc01

[logging_local:vars]
range_logging_enabled=true
range_syslog_enabled=false
```

Windows uses its built-in audit policy and Event Log. Debian and Ubuntu use `auditd`. Local logging doesn't need a syslog server or a forwarder.

## Linux audit rules

The Linux role deploys an `audit.rules` file to `/etc/audit/rules.d/60-range-telemetry.rules`.

To use your own complete audit rules file, set `range_linux_audit_rules_file` to an absolute path on the Ansible controller.

```yaml
range_linux_audit_rules_file: /absolute/path/to/audit.rules
range_linux_system_logs: false
```

Set `range_linux_system_logs: true` only when you also need systemd journal records (this can be noisy).

## SIEM forwarding

First set `range_syslog_enabled: true` for the hosts that should forward in the inventory. Put your real syslog destination in the ignored `ad/<RANGE>/local.yml` file. `ansible/globalsettings.ini` shows the shared settings as commented examples.

```yaml
range_syslog_host: syslog.example.internal
range_syslog_port: 5515
range_syslog_protocol: tcp
```

For Windows forwarding, the logging role uses Fluent Bit over TCP. Put the official Fluent Bit 5.2.2 x64 ZIP on the Ansible controller or set `range_fluentbit_zip` in your private vars file to another absolute path.

```bash
mkdir -p ~/.local/share/cyber-ranges/cache
curl -fL https://packages.fluentbit.io/windows/fluent-bit-5.2.2-win64.zip -o ~/.local/share/cyber-ranges/cache/fluent-bit-5.2.2-win64.zip
```

The role verifies the published SHA-256 on the controller and again after copying it to Windows.

## Example

This example applies logging to EXAMPLE's `dc01` on Ludus:

```bash
ansible-playbook -i ad/EXAMPLE/data/inventory -i ad/EXAMPLE/providers/ludus/inventory -i ansible/globalsettings.ini ansible/logging.yml -e ip_range=10.1.10 -e @ad/EXAMPLE/local.yml --limit dc01
```

If you enabled forwarding, check that a new event from `dc01` shows up in the SIEM.
