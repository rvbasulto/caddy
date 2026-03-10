output "caddy_vm_name" {
  description = "Name of the Caddy VM."
  value       = proxmox_vm_qemu.caddy.name
}

output "caddy_vm_node" {
  description = "Proxmox node hosting the Caddy VM."
  value       = proxmox_vm_qemu.caddy.target_node
}

output "caddy_vm_ip" {
  description = "Static IP of the Caddy VM."
  value       = var.vm_ip
}

output "caddy_ssh_command" {
  description = "SSH command to connect to the Caddy VM."
  value       = "ssh ubuntu@${var.vm_ip}"
}

output "caddy_virtual_hosts" {
  description = "Virtual hosts served by Caddy."
  value = {
    whoami = "https://whoami.home.lab"
    app1   = "https://app1.home.lab"
    app2   = "https://app2.home.lab"
  }
}
