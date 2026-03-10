# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

Home lab project that provisions a Caddy reverse proxy VM on Proxmox using Terraform, then configures it with Ansible. The VM runs Ubuntu 24.04 (`caddy-01` at `192.168.1.100` on Proxmox node `pve03`).

## Deploy sequence

```bash
# 1. Provision VM
cd terraform && terraform init && terraform apply

# 2. Configure VM
cd ../ansible && ansible-playbook site.yml

# 3. Run against a single role (using tags or --start-at-task)
ansible-playbook site.yml --start-at-task "Deploy Caddyfile"

# 4. Ad-hoc connectivity check
ansible all -m ping
```

## Architecture

```
terraform/        → Provisions the Proxmox VM (cloud-init, static IP)
ansible/
  site.yml        → Single play, roles run in order: base → test-backends → lb-backends → caddy
  ansible.cfg     → remote_user=ubuntu, no host key checking, inventory=inventory/hosts.ini
  inventory/      → caddy-01 @ 192.168.1.100
  roles/
    base/         → Installs apt deps (including debian-keyring for Caddy repo), dist-upgrade
    test-backends/  → 3 virtual hosts (whoami:8888, app1:8889, app2:8890) — reverse proxy demo
    lb-backends/    → 3 identical instances (lb-1:9001, lb-2:9002, lb-3:9003) — LB demo
    caddy/          → Installs Caddy, deploys Caddyfile, manages service
```

## Key patterns

**Backend role structure** — both `test-backends` and `lb-backends` follow the same pattern:
- `defaults/main.yml` defines a list of backends (name, port, dir, title)
- `tasks/main.yml` loops over the list: create dir → deploy index.html → deploy systemd unit → enable/start
- `templates/backend.service.j2` runs `python3 -m http.server <port> --directory <dir>` as `www-data`
- `handlers/main.yml` restarts services on unit file changes

**Caddy role** — `Caddyfile.j2` is the single source of truth for virtual hosts. Caddy handler uses `state: reloaded` (sends SIGUSR1 for graceful reload, not a full restart). TLS uses `tls internal` (Caddy's local CA).

**Adding a new virtual host**: add a block to `roles/caddy/templates/Caddyfile.j2` and run `ansible-playbook site.yml`. Caddy reloads automatically via the handler.

**Adding a new backend role**: copy `test-backends/` structure, define the list in `defaults/main.yml`, add the role to `site.yml` before `caddy`.

## Infrastructure details

- Terraform provider: `Telmate/proxmox = 3.0.2-rc04`
- Credentials in `terraform/terraform.tfvars` (Proxmox API token, SSH key)
- DNS: Technitium at `192.168.1.53:5380` — A records must be added manually for each virtual host
- CA root cert (for browser trust): `/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt`
- Caddy config file on VM: `/etc/caddy/Caddyfile`

## Current virtual hosts

| Host | Backend | Purpose |
|------|---------|---------|
| `whoami.home.lab` | `:8888` | System info page |
| `app1.home.lab` | `:8889` | Test backend |
| `app2.home.lab` | `:8890` | Test backend |
| `lb.home.lab` | `:9001 :9002 :9003` | Load balancer demo (round-robin) |
