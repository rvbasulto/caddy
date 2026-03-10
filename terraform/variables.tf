variable "proxmox_api_url" {
  description = "Proxmox API endpoint, e.g. https://pve.local:8006/api2/json."
  type        = string
}

variable "proxmox_api_token_id" {
  description = "Proxmox API token ID in the form user@realm!token."
  type        = string
}

variable "proxmox_api_token_secret" {
  description = "Proxmox API token secret."
  type        = string
  sensitive   = true
}

variable "proxmox_tls_insecure" {
  description = "Allow insecure TLS connections to the Proxmox API."
  type        = bool
  default     = false
}

variable "proxmox_api_timeout" {
  description = "Timeout in seconds for Proxmox API requests."
  type        = number
  default     = 600
}

variable "template_name" {
  description = "Name of the Proxmox VM template to clone."
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key injected via cloud-init."
  type        = string
}

variable "vm_hostname" {
  description = "Hostname for the Caddy VM."
  type        = string
  default     = "caddy-01"
}

variable "vm_target_node" {
  description = "Proxmox node where the VM will be deployed."
  type        = string
  default     = "pve03"
}

variable "vm_ip" {
  description = "Static IP address for the Caddy VM (without prefix length)."
  type        = string
  default     = "192.168.1.100"
}

variable "vm_tags" {
  description = "Tags to apply to the VM."
  type        = string
  default     = "caddy,reverse-proxy"
}

variable "vm_cores" {
  description = "Number of vCPU cores."
  type        = number
  default     = 2
}

variable "vm_sockets" {
  description = "Number of CPU sockets."
  type        = number
  default     = 1
}

variable "vm_memory_mb" {
  description = "Memory in MB."
  type        = number
  default     = 2048
}

variable "vm_disk_gb" {
  description = "Disk size in GB."
  type        = number
  default     = 20
}

variable "vm_storage" {
  description = "Proxmox storage backend for disks and cloud-init."
  type        = string
  default     = "local-lvm"
}

variable "vm_bridge" {
  description = "Network bridge name."
  type        = string
  default     = "vmbr0"
}

variable "network_gateway" {
  description = "Default gateway for the VM network."
  type        = string
  default     = "192.168.1.1"
}

variable "dns_server" {
  description = "Primary DNS server for cloud-init."
  type        = string
  default     = "192.168.1.53"
}

variable "dns_search" {
  description = "DNS search domain for cloud-init."
  type        = string
  default     = "home.lab"
}
