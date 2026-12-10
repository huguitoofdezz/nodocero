# Nodo Cero

## Nombre y descripción del proyecto

- **Proyecto:** Nodo Cero
- **Alumno:** Hugo Fernández Tarazón
- **Ciclo:** 2.º de Administración de Sistemas Informáticos en Red (ASIR)
- **Centro:** IES Conselleria (Valencia)

Nodo Cero es un proyecto académico de una empresa orientada a ofrecer servicios informáticos y de
ciberseguridad a pequeñas y medianas empresas (pymes) de la Comunitat Valenciana. Este repositorio
contiene la infraestructura como código del **laboratorio** que reproduce, a escala reducida, la
infraestructura de una pyme de referencia de 25 usuarios.

## Objetivo de la infraestructura

- Segmentar la red (servidores, administración y usuarios) y protegerla con un firewall perimetral.
- Publicar los servicios de forma segura mediante un proxy inverso con TLS.
- Administrar todo desde un bastión, sin exponer SSH de los servidores.
- Automatizar la configuración con Ansible y los servicios con Docker Compose.
- Monitorizar disponibilidad y rendimiento.
- Hacer copias de seguridad verificadas y probar su restauración.
- Reducir el consumo apagando servicios no críticos fuera de horario y medir el ahorro (Green IT).

Todo funciona en el **PC de clase** (Pentium Gold G5400, 16 GB de RAM, Windows) con **VirtualBox**,
sin virtualización anidada y con presupuesto 0 €. Las VMs se guardan en un disco externo.
Detalles y justificación: [documentacion/00_rediseno_laboratorio.md](documentacion/00_rediseno_laboratorio.md).

## Arquitectura

| VM | Función | Recursos | IP |
|---|---|---|---|
| `nc-fw` | Router y firewall (nftables), NAT y DNAT | 1 vCPU · 512 MB | WAN NAT · 10.10.20.1 · 10.10.40.1 |
| `nc-admin` | Bastión SSH, Ansible, segunda copia | 1 vCPU · 1 GB | 10.10.40.10 |
| `nc-srv01` | Docker: Nginx, Nextcloud, MySQL 8.4, Prometheus, Grafana | 2 vCPU · 4 GB | 10.10.20.10 |

## Tecnologías utilizadas

| Tecnología | Función |
|---|---|
| Oracle VirtualBox | Virtualización en el PC de clase |
| Debian 13 GNU/Linux | Sistema operativo de las 3 VMs |
| nftables | Firewall perimetral y de host |
| Docker y Docker Compose | Ejecución de los servicios en contenedores |
| Nginx | Proxy inverso con TLS y web corporativa |
| MySQL Community Server 8.4 | Base de datos |
| Nextcloud | Archivos compartidos de la pyme |
| Ansible | Automatización de configuración (IaC) |
| Prometheus, node_exporter y Grafana | Monitorización |
| Bash, mysqldump, rsync y systemd | Copias de seguridad y Green IT |
| fail2ban | Protección del acceso SSH |
| Git y GitHub | Control de versiones |

## Estructura del repositorio

```text
nodo_cero/
├── ansible.cfg
├── inventario/hosts.ini            # equipos del laboratorio
├── variables/
│   ├── general.yml                 # red, rutas, horarios
│   └── secretos.yml.example        # copiar a secretos.yml (no se sube)
├── playbooks/
│   ├── site.yml                    # despliegue completo (por etiquetas)
│   └── green_it.yml                # parar/arrancar no críticos bajo demanda
├── roles/
│   ├── base/                       # paquetes, hora, actualizaciones, node_exporter
│   ├── seguridad/                  # SSH, fail2ban, sysctl
│   ├── firewall/                   # nftables (router y hosts)
│   ├── servicios_web/              # Docker + Nginx, MySQL, Nextcloud
│   ├── monitorizacion/             # Prometheus + Grafana
│   ├── copias/                     # copia diaria en nc-srv01
│   ├── green_it/                   # temporizadores y telemetría
│   └── bastion/                    # copia pull en nc-admin
├── plantillas/compose/             # pilas Docker Compose y configuración de Nginx/Prometheus
├── scripts/
│   ├── bootstrap/                  # arranque inicial (red de nc-fw, bastión, claves)
│   ├── copias/                     # backup y traer copias
│   └── green_it/                   # parar/arrancar, telemetría, informe
├── virtualbox/crear_vms.ps1        # crea las VMs en Windows
└── documentacion/                  # rediseño, cambios por tarea, guías, roadmap, evidencias
```

## Puesta en marcha

1. **Fases 1 y 2** (VMs, Debian, red, SSH): [documentacion/02_guia_fase1_virtualbox.md](documentacion/02_guia_fase1_virtualbox.md).
2. **Fase 3 en adelante**, desde `nc-admin`:

```bash
cd ~/nodocero/nodo_cero
cp variables/secretos.yml.example variables/secretos.yml && chmod 600 variables/secretos.yml
nano variables/secretos.yml                       # poner contraseñas propias
ansible nodocero -m ping                          # comprobar conexión
ansible-playbook playbooks/site.yml --tags base,seguridad,firewall --ask-become-pass
ansible-playbook playbooks/site.yml --tags servicios --ask-become-pass
ansible-playbook playbooks/site.yml --ask-become-pass   # resto (monitorización, copias, Green IT)
```

3. Desde el navegador del PC de clase: web `https://127.0.0.1:8443`, Nextcloud `https://127.0.0.1:8444`,
   Grafana `https://127.0.0.1:8445` (certificado autofirmado: aceptar el aviso).

Plan y estado: [documentacion/roadmap.md](documentacion/roadmap.md).
Cambios en las entregas anteriores: [documentacion/01_cambios_por_tarea.md](documentacion/01_cambios_por_tarea.md).
Justificación de las tecnologías que cambian: [documentacion/03_justificacion_tecnologias.md](documentacion/03_justificacion_tecnologias.md).

> Pruebas solo sobre sistemas propios o con autorización. Este repositorio forma parte del
> Proyecto Intermodular de 2.º ASIR.
