resource "proxmox_vm_qemu" "caddy" {
  name        = var.vm_hostname
  target_node = var.vm_target_node
  tags        = var.vm_tags

  clone      = var.template_name
  full_clone = true

  os_type = "cloud-init"
  agent   = 1
  onboot  = true

  cpu {
    cores   = var.vm_cores
    sockets = var.vm_sockets
    type    = "host"
  }

  memory = var.vm_memory_mb

  scsihw = "virtio-scsi-pci"

  disks {
    scsi {
      scsi0 {
        disk {
          size    = var.vm_disk_gb
          storage = var.vm_storage
        }
      }
    }
    ide {
      ide2 {
        cloudinit {
          storage = var.vm_storage
        }
      }
    }
  }

  serial {
    id   = 0
    type = "socket"
  }

  network {
    id        = 0
    model     = "virtio"
    bridge    = var.vm_bridge
    firewall  = false
    link_down = false
  }

  ipconfig0    = "ip=${var.vm_ip}/24,gw=${var.network_gateway}"
  nameserver   = var.dns_server
  searchdomain = var.dns_search

  sshkeys = var.ssh_public_key

  lifecycle {
    ignore_changes = [network, disks]
  }
}
