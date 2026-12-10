# Justificación de las tecnologías que cambian respecto al proyecto inicial

Este documento explica **por qué** cada tecnología del diseño inicial (Tareas 10 y 11) se sustituye,
se retira o se añade. Sirve para la Tarea 11 (stack tecnológico) y para el apartado de diseño de
la memoria.

## Criterios de decisión

Todas las decisiones se han tomado con los mismos criterios, en este orden:

1. **Viabilidad en el equipo real:** PC de clase con Pentium Gold G5400 (2 núcleos / 4 hilos), 16 GB de RAM y Windows, que no se puede formatear.
2. **Coste 0 €:** solo software libre o gratuito, sin licencias.
3. **Estabilidad y evidencias:** que cada componente se pueda instalar, probar y documentar con capturas reales.
4. **Automatización:** que se pueda gestionar como código (Ansible, Docker Compose, Git).
5. **Coherencia con los objetivos de las tareas anteriores:** segmentación, seguridad, copias, monitorización y Green IT.

## Resumen de cambios

| # | Diseño inicial | Diseño nuevo | Tipo de cambio |
|---|---|---|---|
| 1 | Proxmox VE | Oracle VirtualBox | Sustitución |
| 2 | Contenedores LXC / VMs de Proxmox | Docker + Docker Compose | Sustitución |
| 3 | pfSense | Debian 13 + nftables (`nc-fw`) | Sustitución |
| 4 | VLAN 10, 20, 30 y 40 (802.1Q) | Redes internas de VirtualBox + red Docker interna | Adaptación |
| 5 | PostgreSQL | MySQL Community Server 8.4 LTS | Sustitución |
| 6 | ERP | Retirado del laboratorio | Retirada |
| 7 | Nginx con WAF | Nginx con TLS y cabeceras de seguridad (WAF como mejora futura) | Reducción |
| 8 | Proxmox Backup Server | Scripts `mysqldump` + `tar` + `rsync` con temporizadores systemd | Sustitución |
| 9 | UFW o nftables (sin decidir) | nftables | Decisión |
| 10 | Cron | Temporizadores systemd | Sustitución |
| 11 | — | fail2ban | Incorporación |

Se **mantienen** Debian 13, Nginx, Docker, Ansible, Nextcloud, Prometheus, Grafana, Git y GitHub.

---

## 1. Proxmox VE → Oracle VirtualBox

**Motivo principal:** el PC de clase tiene Windows y no se puede sustituir por Proxmox instalado
directamente en el hardware. La única forma de usar Proxmox era dentro de VirtualBox, es decir,
con **virtualización anidada**.

**Problema comprobado en el laboratorio:** con Proxmox VE 9.3.1 dentro de VirtualBox aparecieron
el aviso «KVM virtualisation configured, but not available», cortes de la VM Debian creada dentro
de Proxmox y errores intermitentes de la consola web (`PR_END_OF_FILE_ERROR`), aunque se activó
VT-x/AMD-V anidado. La propia documentación de Proxmox indica que ejecutarlo dentro de VirtualBox
es posible pero no se recomienda para producción, que puede ir muy lento si el anfitrión no cumple
los requisitos y que para alojar VMs dentro hay que activar la virtualización anidada.

**Por qué VirtualBox:**
- Ya está instalado en el PC de clase y es la herramienta que se usa en otras asignaturas.
- Su paquete base es gratuito (licencia GPLv3). El *Extension Pack*, que tiene otra licencia, **no se necesita** en este proyecto.
- Elimina una capa de virtualización: las VMs Debian corren directamente sobre el hipervisor, con el VT-x del G5400.
- Las VMs se guardan en un disco externo y se pueden abrir en otro equipo (*Máquina > Añadir*).

**Lo que se pierde:** la interfaz web centralizada, los clústeres y la alta disponibilidad de Proxmox.
En la propuesta comercial, Proxmox **sigue siendo una opción para clientes** con un servidor dedicado;
solo se descarta para el laboratorio.

## 2. LXC / VMs de Proxmox → Docker + Docker Compose

Sin Proxmox no hay contenedores LXC gestionados. Docker ya figuraba en el stack inicial y ahora pasa
a ser el método principal para desplegar servicios:

- **Menos recursos:** cinco servicios (Nginx, Nextcloud, MySQL, Prometheus, Grafana) en **una sola VM de 4 GB**, en vez de una VM por servicio, que con 2 núcleos sería inviable.
- **Reproducible:** cada servicio está definido en un archivo `compose.yml` versionado en Git; se puede destruir y reconstruir igual.
- **Green IT:** parar y arrancar un servicio es un solo comando (`docker stop` / `docker start`), lo que hace posible la automatización de la Tarea 13.

## 3. pfSense → Debian 13 + nftables

| Criterio | pfSense CE | Debian 13 + nftables |
|---|---|---|
| RAM mínima | 1 GB según el fabricante (Netgate) | La VM funciona con 512 MB |
| Disco mínimo | 8 GB | Mismos 8 GB, sobra espacio |
| Sistema | FreeBSD | Linux: mismo sistema que el resto de VMs |
| Automatización con Ansible | Limitada (configuración en XML, normalmente con la interfaz web) | Completa: las reglas son un archivo de texto generado desde una plantilla |
| Integración en Debian | — | nftables es el sistema de firewall por defecto y recomendado en Debian desde Debian 10 |

**Ventajas adicionales:**
- Las reglas se validan con `nft -c` antes de aplicarlas, así un error no deja el firewall roto.
- El conjunto completo de reglas cabe en un solo archivo legible, lo que facilita documentarlo y corregirlo.
- Se aprende la tecnología que hay por debajo de muchos firewalls Linux.

**Lo que se pierde:** la interfaz web, los paquetes de pfSense (VPN gráfica, IDS) y los informes.
La VPN con WireGuard en `nc-fw` queda como mejora futura.

## 4. VLAN 802.1Q → redes internas de VirtualBox y red Docker interna

Las VLAN reales necesitan un switch gestionable o un puente con etiquetado 802.1Q en el anfitrión,
que no existen en el PC de clase. Cada **red interna de VirtualBox** es un segmento aislado que solo
comunica las VMs conectadas a él, con el mismo efecto práctico que una VLAN.

Se conserva la numeración (`nc-vlan10-usuarios`, `nc-vlan20-servidores`, `nc-vlan40-admin`) y las
subredes 10.10.X.0/24 para que las Tareas 9 y 10 sigan siendo coherentes. La **VLAN 30 (datos)** se
sustituye por una **red Docker interna** (`internal: true`): MySQL no tiene salida a Internet y solo
Nextcloud puede hablar con él.

## 5. PostgreSQL → MySQL Community Server 8.4 LTS

Los documentos anteriores mezclaban PostgreSQL y MySQL. Hay que quedarse con **un único** gestor de
bases de datos, y se elige MySQL por estos motivos:

- **Preferencia y experiencia del equipo:** es el gestor que se trabaja en el ciclo y la preferencia declarada del proyecto.
- **Versión con soporte largo:** MySQL 8.0 dejó de tener soporte en abril de 2026. La 8.4 es la versión LTS de la serie 8.x, con soporte previsto hasta 2032.
- **Compatible con Nextcloud:** la versión actual de Nextcloud exige como mínimo MySQL 8.4 LTS y lo incluye en su lista de bases de datos soportadas.
- **Copias sencillas:** `mysqldump --single-transaction` permite copias coherentes sin parar el servicio.
- Gratuito (MySQL Community Server).

**Consecuencia:** el ERP basado en PostgreSQL ya no tiene cabida (ver el punto siguiente).

## 6. ERP → retirado del laboratorio

- El ERP libre más habitual para pymes, **Odoo**, solo funciona con PostgreSQL. Su documentación lo presenta como una decisión de diseño: no admite MySQL.
- Mantenerlo obligaría a tener **dos** gestores de bases de datos y una carga de RAM que no cabe junto al resto de servicios en el G5400.
- El ERP no es el núcleo del negocio de Nodo Cero, que vende sistemas, redes y ciberseguridad, no implantación de software de gestión.

En la propuesta comercial, el ERP del cliente se trata como **un servicio que Nodo Cero protege y
respalda** (firewall, copias, monitorización), no como algo que se despliega en el laboratorio.

## 7. Nginx con WAF → Nginx con TLS y cabeceras de seguridad

Nginx se mantiene como proxy inverso. El **WAF no se instala en el laboratorio**:

- Un WAF libre (ModSecurity con el conjunto de reglas OWASP CRS) consume CPU en cada petición, y el G5400 solo tiene 2 núcleos para todo el laboratorio.
- Necesita un ajuste de reglas para que no bloquee el uso normal de Nextcloud, algo difícil de evaluar con el tiempo disponible.

**Medidas que sí se aplican en su lugar:** TLS 1.2/1.3, cabeceras de seguridad (HSTS, `X-Content-Type-Options`,
`X-Frame-Options`, CSP), ocultación de la versión de Nginx, publicación de solo 3 puertos a través del
firewall y MySQL aislado. **Mejora futura:** ModSecurity + OWASP CRS en el contenedor del proxy.

## 8. Proxmox Backup Server → scripts de copia con systemd

- **Proxmox Backup Server depende de Proxmox:** sin Proxmox VE no hay copias de VMs que gestionar.
- **Requisitos:** para Proxmox Backup Server se recomiendan al menos 4 núcleos y 4 GiB de RAM. El G5400 tiene 2 núcleos para todo el laboratorio.
- **Lo que hay que proteger son los datos, no las VMs:** las VMs se reconstruyen con Ansible y Docker Compose. Lo que no se puede reconstruir son la base de datos y los archivos de Nextcloud.

**Solución:** `mysqldump` + `tar` en `nc-srv01` (copia 1), `rsync` en modo *pull* desde `nc-admin`
con verificación SHA-256 (copia 2) y una copia semanal fuera del disco (copia 3). Así se aplica la
regla 3-2-1 de la Tarea 8 con herramientas estándar de Linux.

## 9. UFW o nftables → nftables

UFW es una capa sobre iptables/nftables pensada para reglas sencillas en un solo equipo. Como el
router (`nc-fw`) necesita NAT, DNAT y reglas entre redes, que UFW no gestiona bien, se usa **nftables
en todas las VMs**: una sola tecnología y una sola sintaxis en todo el proyecto.

En `nc-srv01`, el firewall del host usa una tabla propia (`nodocero_host`) en lugar de borrar todas
las reglas, para no eliminar las que crea Docker.

## 10. Cron → temporizadores systemd

El enunciado de la Tarea 13 pide «scripts Cron, playbooks Ansible/IaC **o mecanismos equivalentes**».
Se usan temporizadores systemd por estos motivos:

- **El PC de clase se apaga por la noche.** Con `Persistent=true`, una copia programada a las 02:00 se ejecuta al arrancar el equipo. Cron simplemente se la saltaría.
- La salida y los errores quedan en el registro del sistema (`journalctl -u nodocero-backup`), lo que facilita aportar evidencias.
- `systemctl list-timers` muestra en una sola pantalla todas las tareas programadas, con la próxima ejecución.

Los mismos scripts funcionarían igual con cron si el tribunal lo pidiera.

## 11. Incorporación: fail2ban

El bastión `nc-admin` recibe SSH desde fuera del firewall (puerto 2222). fail2ban bloquea en nftables
las IP con varios intentos fallidos, lo que completa el bastionado de SSH (sin root, solo el usuario
administrador y, al terminar la instalación, solo con clave).

---

## Fuentes

- Proxmox VE Wiki: *Proxmox VE inside VirtualBox* y *Nested Virtualization* — https://pve.proxmox.com/wiki/VirtualBox · https://pve.proxmox.com/wiki/Nested_Virtualization
- Netgate: *pfSense Minimum Hardware Requirements* — https://docs.netgate.com/pfsense/en/latest/hardware/minimum-requirements.html
- Debian Wiki: *nftables* — https://wiki.debian.org/nftables
- endoflife.date: *MySQL* — https://endoflife.date/mysql
- Nextcloud: *System requirements* y *Upgrade to Nextcloud 35* — https://docs.nextcloud.com/server/stable/admin_manual/installation/system_requirements.html
- Odoo Development Essentials (O'Reilly): arquitectura de Odoo, solo PostgreSQL — https://www.oreilly.com/library/view/odoo-11-development/9781788477796/
- Proxmox Backup Server: *Installation – System Requirements* — https://pbs.proxmox.com/docs/installation.html
- Oracle VirtualBox: *Licensing FAQ* — https://www.virtualbox.org/wiki/Licensing_FAQ

Consultadas el 10/12/2026.
