# Caddy Reverse Proxy — Home Lab

Proyecto de infraestructura como código para desplegar una VM con [Caddy](https://caddyserver.com/) como reverse proxy y load balancer en un entorno home lab sobre Proxmox.

La VM se provisiona con **Terraform** y se configura con **Ansible**.

---

## Arquitectura

```
Internet / LAN
      │
      ▼
┌─────────────────────────────────────────────┐
│  caddy-01  (192.168.1.100)  Ubuntu 24.04    │
│                                             │
│  Caddy (HTTPS :443)                         │
│  ├── whoami.home.lab  → :8888  (python)     │
│  ├── app1.home.lab    → :8889  (python)     │
│  ├── app2.home.lab    → :8890  (python)     │
│  └── lb.home.lab      → :9001 / :9002 / :9003  (round-robin)
└─────────────────────────────────────────────┘
```

Caddy actúa como único punto de entrada HTTPS. Los backends son servidores Python (`http.server`) corriendo como servicios systemd bajo el usuario `www-data`. TLS se gestiona internamente con la CA local de Caddy (sin ACME / Let's Encrypt).

---

## Prerequisitos

### Herramientas locales

| Herramienta | Versión mínima |
|-------------|----------------|
| Terraform   | >= 1.6.0       |
| Ansible     | >= 2.14        |
| Python      | >= 3.10 (para Ansible) |

### Infraestructura

- **Proxmox VE** con acceso API (token con permisos de VM)
- **Template de VM** en Proxmox: `ubuntu-2404-cloudinit-template` (Ubuntu 24.04 con cloud-init)
- **DNS interno**: Technitium (u otro) con registros A apuntando a `192.168.1.100`
- **SSH**: llave pública configurada en `terraform.tfvars`

---

## Configuración inicial

### 1. Clonar el repositorio

```bash
git clone <repo-url>
cd caddy
```

### 2. Configurar Terraform

Edita `terraform/terraform.tfvars` con los valores de tu entorno:

```hcl
proxmox_api_url          = "https://<tu-proxmox>:8006/api2/json"
proxmox_api_token_id     = "terraform@pve!terraform"
proxmox_api_token_secret = "<tu-secret>"
proxmox_tls_insecure     = true   # si usas TLS autofirmado en Proxmox

template_name            = "ubuntu-2404-cloudinit-template"
ssh_public_key           = "ssh-ed25519 AAAA..."

vm_hostname              = "caddy-01"
vm_target_node           = "pve03"
vm_ip                    = "192.168.1.100"
vm_cores                 = 2
vm_memory_mb             = 2048
vm_disk_gb               = 20
```

### 3. Configurar DNS

Agrega los siguientes registros A en tu DNS interno (ej. Technitium en `192.168.1.53:5380`):

| Hostname | IP |
|----------|----|
| `caddy-01.home.lab` | `192.168.1.100` |
| `whoami.home.lab` | `192.168.1.100` |
| `app1.home.lab` | `192.168.1.100` |
| `app2.home.lab` | `192.168.1.100` |
| `lb.home.lab` | `192.168.1.100` |

---

## Despliegue

### Paso 1 — Provisionar la VM con Terraform

```bash
cd terraform
terraform init
terraform apply
```

Terraform crea la VM en Proxmox con IP estática, cloud-init y la llave SSH configurada.

### Paso 2 — Configurar la VM con Ansible

```bash
cd ../ansible
ansible all -m ping    # verificar conectividad
ansible-playbook site.yml
```

Ansible ejecuta los roles en orden:

1. **base** — paquetes del sistema, deshabilita cloud-init network management
2. **test-backends** — crea 3 backends independientes (whoami, app1, app2)
3. **lb-backends** — crea 3 instancias idénticas para demostrar load balancing
4. **caddy** — instala Caddy, despliega el Caddyfile, habilita el servicio

---

## Virtual hosts

### Reverse proxy (1:1)

Cada virtual host apunta a un backend distinto:

| URL | Puerto interno | Descripción |
|-----|---------------|-------------|
| `https://whoami.home.lab` | 8888 | Información del sistema (hostname, IP, OS, RAM) |
| `https://app1.home.lab` | 8889 | Backend de prueba #1 |
| `https://app2.home.lab` | 8890 | Backend de prueba #2 |

### Load balancer (round-robin)

Un solo virtual host distribuye el tráfico entre 3 instancias idénticas:

| URL | Backends |
|-----|---------|
| `https://lb.home.lab` | 9001, 9002, 9003 (round-robin) |

Cada instancia sirve una página que muestra su puerto e instancia — así se puede observar la distribución de Caddy en tiempo real.

---

## Confiar en la CA local de Caddy

Caddy genera su propia CA para los certificados internos. Para que los navegadores confíen en ella:

**Descargar el certificado raíz desde la VM:**

```bash
scp ubuntu@192.168.1.100:/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt ./caddy-root.crt
```

**Instalar en el sistema / navegador:**

- **Linux (Chrome/Chromium):** importar en `chrome://settings/certificates` → Autoridades
- **Linux (Firefox):** `about:preferences#privacy` → Ver certificados → Importar
- **Linux (sistema):** `sudo cp caddy-root.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates`
- **macOS:** doble clic en el `.crt` → Llavero → marcar como "Siempre confiar"
- **Windows:** doble clic → Instalar certificado → Almacén: Entidades de certificación raíz de confianza

---

## Verificación

### Backends activos en la VM

```bash
ssh ubuntu@192.168.1.100 'systemctl status whoami-backend app1-backend app2-backend lb-1-backend lb-2-backend lb-3-backend'
```

### Respuesta de un virtual host

```bash
curl -sk https://whoami.home.lab | grep -i hostname
```

### Test de round-robin (12 requests → ~4 por backend)

```bash
for i in $(seq 1 12); do
  port=$(curl -sk https://lb.home.lab | grep -A1 "Backend port" | grep -oP '90[0-9]{2}')
  echo "Request $i → :$port"
done
```

Salida esperada:
```
Request 1  → :9001
Request 2  → :9002
Request 3  → :9003
Request 4  → :9001
...
```

### Logs de Caddy

```bash
ssh ubuntu@192.168.1.100 'journalctl -u caddy -f'
```

---

## Agregar un nuevo virtual host

1. Edita `ansible/roles/caddy/templates/Caddyfile.j2` y agrega el bloque:

```caddyfile
mi-app.home.lab {
  tls internal
  reverse_proxy localhost:PUERTO
}
```

2. Agrega el registro DNS correspondiente.

3. Re-ejecuta Ansible:

```bash
cd ansible && ansible-playbook site.yml
```

Caddy recarga la configuración de forma graceful (SIGUSR1) sin interrumpir conexiones activas.

---

## Estructura del repositorio

```
caddy/
├── terraform/
│   ├── main.tf          # Recurso proxmox_vm_qemu
│   ├── variables.tf     # Todas las variables con defaults
│   ├── provider.tf      # Telmate/proxmox 3.0.2-rc04
│   ├── outputs.tf       # IP, SSH command, virtual hosts
│   └── terraform.tfvars # Valores locales (no commitear secrets)
│
└── ansible/
    ├── site.yml          # Play principal
    ├── ansible.cfg       # remote_user=ubuntu, inventory path
    ├── inventory/
    │   └── hosts.ini     # caddy-01 @ 192.168.1.100
    └── roles/
        ├── base/         # apt deps + dist-upgrade
        ├── test-backends/ # whoami, app1, app2
        ├── lb-backends/  # lb-1, lb-2, lb-3
        └── caddy/        # instalación y configuración de Caddy
```
