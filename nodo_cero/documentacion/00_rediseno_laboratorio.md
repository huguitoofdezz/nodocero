# Nodo Cero · Rediseño del laboratorio para el PC de clase

**Fecha de la decisión:** 10/12/2026
**Estado:** diseño aprobado, implantación en curso (ver [roadmap](roadmap.md)).

## 1. Por qué se rediseña

El diseño anterior se apoyaba en Proxmox VE. Al probar Proxmox dentro de VirtualBox, la
virtualización anidada dio problemas (KVM no disponible de forma estable, cortes de la VM y
errores de la consola web). Además, el equipo real de trabajo es el **PC de clase**, que
tiene Windows y no puede sustituirse por Proxmox en bare metal.

Por tanto, el laboratorio se rediseña para:

- funcionar en el PC de clase **sin virtualización anidada**;
- usar únicamente **software gratuito** y el hardware existente (presupuesto 0 €);
- ser **portátil**: las VMs se guardan en un disco duro externo para poder seguir trabajando en casa;
- mantener los objetivos de las tareas anteriores (segmentación, firewall, proxy inverso,
  base de datos, automatización, monitorización, copias y Green IT).

## 2. Equipo de trabajo

| Dato | Valor |
|---|---|
| Equipo | PC de clase (puesto `ori3-fp-58227`) |
| CPU | Intel Pentium Gold G5400 (2 núcleos / 4 hilos, VT-x) |
| RAM | 16 GB |
| Sistema anfitrión | Windows |
| Hipervisor | Oracle VirtualBox (gratuito) |
| Almacenamiento de las VMs | Disco duro externo USB del alumno (carpeta `NodoCero\VMs`) |
| Presupuesto | 0 € |

> El Pentium G5400 tiene solo 2 núcleos. Por eso se limita el laboratorio a **3 VMs pequeñas**
> y los servicios se ejecutan en contenedores Docker dentro de una sola VM de servidor.

## 3. Arquitectura nueva

```text
                          PC DE CLASE (Windows + VirtualBox)
                          Navegador / SSH desde el anfitrión
                                       │  127.0.0.1:2222 / 8443 / 8444 / 8445
                                       ▼  (reenvío de puertos NAT de VirtualBox)
                         ┌───────────────────────────────┐
              Internet ◄─┤  nc-fw  (Debian 13, nftables) │  enp0s3 = WAN (NAT, 10.0.2.15)
                         │  router + firewall + DNAT     │
                         └──┬─────────────┬───────────┬──┘
              enp0s8        │             │ enp0s9    │ enp0s10 (opcional)
        10.10.20.1/24       │  10.10.40.1/24          │ 10.10.10.1/24
   ┌────────────────────────┴───┐ ┌───────┴────────┐ ┌┴──────────────────┐
   │ Red interna                │ │ Red interna    │ │ Red interna       │
   │ "nc-vlan20-servidores"     │ │ "nc-vlan40-    │ │ "nc-vlan10-       │
   │                            │ │  admin"        │ │  usuarios"        │
   │ nc-srv01  10.10.20.10      │ │ nc-admin       │ │ VM cliente de     │
   │ Debian 13 + Docker Compose │ │ 10.10.40.10    │ │ pruebas (solo     │
   │  ├─ nc-proxy  (Nginx, TLS) │ │ Bastión SSH    │ │ cuando se         │
   │  ├─ nc-nextcloud           │ │ Ansible        │ │ necesite)         │
   │  ├─ nc-mysql  (MySQL 8.4)  │ │ 2.ª copia de   │ └───────────────────┘
   │  ├─ nc-prometheus          │ │ seguridad      │
   │  └─ nc-grafana             │ └────────────────┘
   └────────────────────────────┘
```

### 3.1 Máquinas virtuales

| VM | Función | vCPU | RAM | Disco (dinámico) | Red |
|---|---|---|---|---|---|
| `nc-fw` | Router y firewall perimetral con **nftables** (sustituye a pfSense), NAT y DNAT | 1 | 512 MB | 8 GB | NAT + 2 redes internas (+1 opcional) |
| `nc-admin` | **Bastión** de administración, nodo de control **Ansible**, segunda copia de seguridad | 1 | 1 GB | 20 GB | `nc-vlan40-admin` |
| `nc-srv01` | Servidor de servicios con **Docker Compose**: Nginx, Nextcloud, MySQL, Prometheus, Grafana | 1 | 4 GB | 40 GB | `nc-vlan20-servidores` |
| **Total** | | 3 | **5,5 GB** | 68 GB máx. | |

Con 16 GB quedan unos 10 GB para Windows y otras aplicaciones. Si un día hiciera falta,
`nc-srv01` funciona con 3 GB y `nc-admin` con 768 MB.

### 3.2 Direccionamiento

| Red (VirtualBox) | Equivale a | Subred | Puerta de enlace | Equipos |
|---|---|---|---|---|
| NAT (adaptador 1 de `nc-fw`) | WAN | 10.0.2.0/24 | 10.0.2.2 | `nc-fw` 10.0.2.15 (DHCP) |
| Red interna `nc-vlan20-servidores` | VLAN 20 servidores | 10.10.20.0/24 | 10.10.20.1 | `nc-srv01` 10.10.20.10 |
| Red interna `nc-vlan40-admin` | VLAN 40 administración | 10.10.40.0/24 | 10.10.40.1 | `nc-admin` 10.10.40.10 |
| Red interna `nc-vlan10-usuarios` (opcional) | VLAN 10 usuarios | 10.10.10.0/24 | 10.10.10.1 | cliente de pruebas 10.10.10.50 |

**VLAN 30 (datos):** en el diseño anterior separaba la base de datos. Ahora MySQL vive en
`nc-srv01`, dentro de una **red Docker interna** (`backend`, `internal: true`) a la que solo
accede Nextcloud. Se documenta como segmentación lógica equivalente.

DNS de las VMs internas: 1.1.1.1 y 9.9.9.9 (salen a Internet a través de `nc-fw`).

### 3.3 Acceso desde el PC de clase

VirtualBox reenvía puertos del anfitrión a `nc-fw`, y `nc-fw` los redirige (DNAT) al equipo interno.
Así no hace falta un adaptador «solo anfitrión», que cambia de nombre entre Windows y Linux y
rompería la portabilidad del disco externo.

| Desde Windows | Llega a | Servicio |
|---|---|---|
| `ssh -p 2221 hugo@127.0.0.1` | `nc-fw:22` | Gestión del firewall (solo durante la instalación; luego se cierra) |
| `ssh -p 2222 hugo@127.0.0.1` | `nc-admin:22` | **Bastión**: punto de entrada para administrar todo |
| `https://127.0.0.1:8443` | `nc-srv01` → Nginx | Web corporativa de Nodo Cero |
| `https://127.0.0.1:8444` | `nc-srv01` → Nginx → Nextcloud | Nube de archivos de la pyme |
| `https://127.0.0.1:8445` | `nc-srv01` → Nginx → Grafana | Paneles de monitorización |

### 3.4 Política del firewall (`nc-fw`)

| Origen → Destino | Permitido |
|---|---|
| Administración → cualquier red | Todo (los administradores gestionan desde el bastión) |
| Servidores → Internet | Sí (actualizaciones e imágenes Docker) |
| Servidores → Administración | Solo `nc-srv01` → `nc-admin:9100` (métricas) |
| Usuarios → Servidores | Solo TCP 8443, 8444 y 8445 |
| Usuarios → Administración | **Denegado** |
| WAN → interior | Solo lo publicado por DNAT (2222, 8443-8445) |
| Cualquier otro tráfico | Denegado (política por defecto `drop`) |

Las copias de seguridad siguen un modelo **pull**: es `nc-admin` quien se conecta a `nc-srv01`
para traerlas. Si el servidor se viera comprometido, no podría borrar la segunda copia.

## 4. Stack tecnológico definitivo

| Componente | Uso | Sustituye a |
|---|---|---|
| Oracle VirtualBox | Hipervisor en el PC de clase | Proxmox VE |
| Debian 13 (sin entorno gráfico) | Sistema base de las 3 VMs | — |
| nftables | Firewall perimetral y de cada host | pfSense / UFW |
| Docker + Docker Compose | Despliegue reproducible de servicios | Contenedores LXC de Proxmox |
| Nginx | Proxy inverso con TLS, cabeceras de seguridad y web corporativa | Nginx/WAF (el WAF queda como mejora futura) |
| **MySQL Community 8.4 LTS** | Base de datos única del proyecto | PostgreSQL (se elimina) |
| Nextcloud | Archivos compartidos de la pyme | Nextcloud (se mantiene) |
| Ansible | Automatización (IaC) desde el bastión | Se mantiene |
| Prometheus + node_exporter + Grafana | Monitorización | Se mantiene |
| Scripts Bash + mysqldump + rsync + temporizadores systemd | Copias de seguridad 3-2-1 adaptadas | Proxmox Backup Server |
| fail2ban + SSH con claves | Bastionado del acceso remoto | — |
| Git + GitHub | Control de versiones y entrega | Se mantiene |

**Componentes retirados:** Proxmox VE, Proxmox Backup Server, pfSense, PostgreSQL, el ERP y el WAF (justificación completa en [03_justificacion_tecnologias.md](03_justificacion_tecnologias.md)).
El ERP se elimina porque los ERP libres habituales (Odoo, por ejemplo) requieren PostgreSQL y
consumen más RAM de la disponible; su función se cubre en la propuesta comercial como servicio
externo, no como parte del laboratorio.

## 5. Copias de seguridad (3-2-1 adaptada al laboratorio)

| Copia | Dónde | Cómo |
|---|---|---|
| 1 | `nc-srv01:/srv/copias` | `mysqldump` + `tar` de configuración y datos de Nextcloud, diaria, 7 días de retención |
| 2 | `nc-admin:/srv/copias/nc-srv01` | `nc-admin` la trae con `rsync` (pull) y verifica el `sha256`, 14 días |
| 3 (fuera de línea) | PC anfitrión → OneDrive del centro o un USB distinto | Copia semanal manual con `scp` |

Los temporizadores usan `Persistent=true`: como el PC de clase se apaga por la noche, la copia
se ejecuta al arrancar si no pudo hacerse a su hora.

**Limitación reconocida:** en el laboratorio, las copias 1 y 2 están en el mismo disco físico
(el disco externo). En un cliente real irían a hardware distinto.

## 6. Riesgos y medidas

| Riesgo | Medida |
|---|---|
| **Hyper-V activo en el Windows de clase** (comprobado el 16/12/2026 en `VBox.log`: «VT-x is not available», VirtualBox funciona sobre Hyper-V, el llamado «modo tortuga») | Todas las VMs con **1 vCPU**: con 2 vCPU, `nc-srv01` sufrió bloqueos de CPU (`soft lockup ... stuck for 213s`) durante la inicialización de MySQL. Es también la causa más probable de los fallos de Proxmox anidado. Desactivar Hyper-V requiere permisos de administrador del centro |
| Solo 2 núcleos | 3 VMs, arranque por fases, Grafana y Nextcloud apagables fuera de horario (Green IT) |
| Disco externo USB (lento y extraíble) | Discos VDI dinámicos con **caché de E/S del anfitrión** activada en el controlador SATA; MySQL sin binlog y con `innodb_flush_log_at_trx_commit=2`; no desconectar con VMs encendidas; copia 3 fuera del disco. **Medido el 16/12/2026:** sin estos ajustes, la primera inicialización de MySQL tardó 33 minutos |
| Cambio de letra de unidad entre equipos | Al llevar el disco a otro PC: *Máquina > Añadir* y elegir el `.vbox`; la ISO se desconecta tras instalar |
| Quedarse sin acceso SSH por un error de firewall | Ansible valida las reglas con `nft -c` antes de aplicarlas; acceso por consola de VirtualBox siempre disponible |
| Contraseñas en el repositorio | `variables/secretos.yml` y `.env` en `.gitignore`; solo se sube el `.example` |
