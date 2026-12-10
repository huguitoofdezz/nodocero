# Cambios que el rediseño introduce en cada tarea

Este documento indica **qué hay que cambiar en cada entrega** para que todas sean coherentes
con el [rediseño del laboratorio](00_rediseno_laboratorio.md). Los textos propuestos pueden
pegarse en los documentos originales (Word) respetando su estructura.

Leyenda de estado: **Propuesto** (diseño) · **Configurado** (instalado) · **Probado** (verificado con evidencia) · **Medido** (con datos reales).

---

## Tareas 1-5 · Oportunidad y planificación

**Sin cambios de fondo.** Solo revisar si el Canvas (bloque *Recursos clave*) o el DAFO
mencionan Proxmox. Si lo hacen, sustituir por:

> Recursos clave: laboratorio virtualizado con VirtualBox y software libre (Debian, Docker,
> Ansible, nftables), ejecutable en hardware modesto y reutilizado.

En el DAFO puede añadirse como **fortaleza**: «Soluciones que funcionan en hardware existente
de bajo coste (Pentium G5400, 16 GB), sin licencias».

## Tarea 6 · Memoria del proyecto

La memoria actual no cita tecnologías concretas, así que solo cambia el apartado
**3. Diseño y elaboración del proyecto** cuando se redacte, y el **4. Ejecución**:

> El laboratorio se implanta en un PC con Windows mediante Oracle VirtualBox, con tres
> máquinas virtuales Debian 13: un router-firewall con nftables (`nc-fw`), un bastión de
> administración con Ansible (`nc-admin`) y un servidor de servicios con Docker Compose
> (`nc-srv01`) que ejecuta Nginx, Nextcloud, MySQL, Prometheus y Grafana. Se descartó Proxmox
> VE porque su ejecución anidada dentro de VirtualBox resultó inestable en el equipo disponible.

## Tarea 7 · Manual de identidad

**Sin cambios.** La web corporativa de `nc-srv01` usa la paleta azul oscuro y cian del manual.

## Tarea 8 · Memoria RSE y ODS

Cambios puntuales:

| Donde diga | Sustituir por |
|---|---|
| Proxmox / consolidación con Proxmox | Consolidación de servicios en contenedores Docker dentro de una única VM |
| Proxmox Backup Server | Copias con `mysqldump`, `tar` y `rsync` programadas con systemd (3-2-1 adaptada) |
| PUE de un CPD | Se mantiene como concepto; en el laboratorio se mide el consumo estimado del PC y de los contenedores |
| Alta disponibilidad con clúster | Alta disponibilidad **no se implementa** en el laboratorio (un solo host); se propone para clientes reales como mejora futura |

Los objetivos RTO/RPO de 4 horas se mantienen: la copia diaria da un RPO de 24 h en el
laboratorio. Indicarlo con honestidad o proponer dos copias diarias en un cliente real.

## Tarea 9 · Memoria de requisitos

**Actualizada:** `Tarea_9_Memoria_Requisitos_Nodo_Cero_v2.docx`. La propuesta para el cliente se mantiene con Proxmox; se cambian el ERP por la aplicación comercial existente del cliente, se fija MySQL 8.4 y se añade el apartado 5.4, «Entorno de laboratorio».

Se mantiene el escenario (pyme de 25 usuarios, disponibilidad objetivo 99,5 %, RTO/RPO 4 h).
Añadir un apartado **«Entorno de laboratorio»**:

> Para validar la solución se dispone de un PC con Pentium Gold G5400 (2 núcleos), 16 GB de
> RAM y Windows, con VirtualBox. El laboratorio reproduce la infraestructura de la pyme a
> escala reducida: 3 VMs que suman 4 vCPU y 5,5 GB de RAM. Los requisitos de rendimiento para
> 25 usuarios no se pueden comprobar en este entorno; se validan los funcionales y de seguridad.

Requisito de base de datos: **MySQL Community Server 8.4 LTS** (eliminar PostgreSQL).

## Tarea 10 · Arquitectura

**Es la tarea con más cambios.** Sustituir el diagrama y las tablas por los de
[00_rediseno_laboratorio.md](00_rediseno_laboratorio.md), apartados 3.1 a 3.4.

| Elemento anterior | Elemento nuevo |
|---|---|
| Proxmox VE (hipervisor) | Oracle VirtualBox en el PC de clase |
| pfSense | `nc-fw`: Debian 13 + nftables |
| VLAN 10, 20, 30, 40 | Redes internas de VirtualBox `nc-vlan10-usuarios`, `nc-vlan20-servidores`, `nc-vlan40-admin`; VLAN 30 → red Docker interna `backend` |
| Nginx/WAF | Contenedor `nc-proxy` (Nginx) con TLS y cabeceras de seguridad; WAF como mejora futura |
| ERP | Retirado del laboratorio (ver justificación en el rediseño) |
| Nextcloud | Contenedor `nc-nextcloud` |
| PostgreSQL | Contenedor `nc-mysql` (MySQL 8.4) |
| Bastión + Ansible | `nc-admin` (se mantiene la idea) |
| Prometheus/Grafana | Contenedores `nc-prometheus` y `nc-grafana` + node_exporter en las 3 VMs |
| Proxmox Backup Server | Scripts de copia + `rsync` pull a `nc-admin` |

Sustituir `inventario_ansible_nodo_cero.ini` por [`inventario/hosts.ini`](../inventario/hosts.ini)
y `preparar_entorno_ansible.sh` por [`scripts/bootstrap/preparar_bastion.sh`](../scripts/bootstrap/preparar_bastion.sh).

Las pruebas pendientes de esta tarea pasan al plan de pruebas del [roadmap](roadmap.md).

## Tarea 11 · Stack tecnológico

Sustituir la tabla del stack por la del apartado 4 del rediseño. La justificación completa de cada
cambio está en [03_justificacion_tecnologias.md](03_justificacion_tecnologias.md). Resumen:

1. **VirtualBox en lugar de Proxmox:** el PC de clase tiene Windows y la virtualización anidada fue inestable.
2. **nftables en lugar de pfSense:** pfSense (FreeBSD) necesita más recursos y no se automatiza bien con Ansible; nftables es nativo de Debian y se gestiona como código.
3. **MySQL en lugar de PostgreSQL:** una sola base de datos para todo el proyecto, compatible con Nextcloud, y preferencia del equipo.
4. **Docker Compose:** permite levantar, parar (Green IT) y reconstruir servicios con un archivo versionado en Git.

## Tarea 12 · Repositorio Git

**Actualizado en GitHub** (`huguitoofdezz/nodocero`). La estructura de la tarea se conserva
(`playbooks/`, `roles/`, `variables/`, `plantillas/`, `inventario/`, `documentacion/`) y se
amplía con:

- roles `seguridad`, `monitorizacion`, `servicios_web` y `firewall` (los cuatro de la tarea) más `base`, `copias`, `green_it` y `bastion`;
- `virtualbox/crear_vms.ps1` para crear las VMs en el PC de clase;
- `scripts/` con copias, Green IT y arranque inicial;
- documentación del rediseño, roadmap y lista de evidencias.

En el documento de la tarea, actualizar la captura del árbol del repositorio y añadir la URL:
`https://github.com/huguitoofdezz/nodocero`.

## Tarea 13 · Plan Green IT y auditoría energética

**Actualizada:** `Tarea_13_Plan_Green_IT_Auditoria_Energetica_Nodo_Cero_v2.docx`, con los temporizadores, el script y el playbook reales del laboratorio, y el cálculo con telemetria.csv.

El ejemplo de **apagar una VM de Proxmox** se sustituye por **parar contenedores no críticos**.

**Inventario clasificado (nuevo):**

| Servicio | Equipo | Clasificación | Horario |
|---|---|---|---|
| `nc-fw` | VM | Crítico | 24/7 |
| `nc-proxy` (Nginx + web) | Contenedor | Crítico | 24/7 |
| `nc-mysql` | Contenedor | Crítico | 24/7 |
| `nc-prometheus` | Contenedor | Crítico (sin él no hay medición) | 24/7 |
| `nc-nextcloud` | Contenedor | No crítico fuera de horario | L-V 07:45-20:00 |
| `nc-grafana` | Contenedor | No crítico | L-V 07:45-20:00 |
| `nc-admin` | VM | No crítico | Solo cuando se administra |

**Automatización:** `scripts/green_it/nodocero-green.sh` (parar/arrancar), programado con
temporizadores systemd por el rol `green_it`, y bajo demanda con
`ansible-playbook playbooks/green_it.yml -e accion=parar`.

**Telemetría:** `nodocero-telemetria.sh` registra cada 5 minutos el CPU y la RAM de cada
contenedor en `/var/log/nodocero/telemetria.csv`. `nodocero-informe-green.py` calcula horas de
CPU evitadas, kWh, euros y kg de CO2e.

**Importante:** los valores del documento anterior estaban **simulados**. Los nuevos deben salir
de `telemetria.csv`. El precio del kWh y el factor de emisión se toman de una fuente citada
(factura eléctrica o tarifa PVPC del día, y factor de emisión publicado por REE o la CNMC del año
en curso), nunca inventados. La potencia por núcleo (27 W = 54 W de TDP / 2 núcleos del G5400)
es una **cota superior estimada** y debe indicarse como tal.

## Tarea 14 · Roadmap

Sustituir el plan de diez semanas por el de [roadmap.md](roadmap.md), que sigue el orden real
de instalación y tiene en cuenta las vacaciones de Navidad.
