# Roadmap de implantación (Tarea 14)

Plan **estimado** desde el 10/12/2026. Cada fase termina cuando sus pruebas están superadas y
las evidencias guardadas en `documentacion/evidencias/` (ver [lista de evidencias](evidencias/README.md)).

Como las VMs están en el disco externo, las semanas de vacaciones pueden aprovecharse en casa.

| Fase | Semana | Trabajo | Prueba de cierre | Estado |
|---|---|---|---|---|
| 0 | 10-12 dic | Rediseño, actualización del repositorio y de la documentación | Repositorio actualizado en GitHub | **Hecho** (10/12) |
| 1 | 10-18 dic | Crear las 3 VMs en el disco externo; instalar Debian 13 en `nc-fw`; red básica y NAT | Desde `nc-fw`: `curl -I https://deb.debian.org` devuelve 200 | Pendiente |
| 2 | 14-22 dic | Instalar Debian en `nc-admin` y `nc-srv01` con IP fija; SSH con claves desde el bastión | `ssh nc-srv01` desde `nc-admin` sin contraseña | **En curso**: `nc-admin` instalado con Ansible, clave SSH y repositorio; falta instalar `nc-srv01` y repartir claves |
| 3 | Navidad (opcional) / 8-15 ene | Ansible: roles `base`, `seguridad`, `firewall` | Matriz de pruebas del firewall (apartado 3.4 del rediseño) | Pendiente |
| 4 | 11-22 ene | Docker en `nc-srv01`; Nginx + MySQL + Nextcloud | Acceso a `https://127.0.0.1:8443` y `:8444` desde Windows | Pendiente |
| 5 | 18-29 ene | Monitorización: node_exporter, Prometheus, Grafana | Panel con las 3 VMs en `https://127.0.0.1:8445` | Pendiente |
| 6 | 25 ene-5 feb | Copias de seguridad y **prueba de restauración** | Restaurar la base de datos de Nextcloud desde la copia de `nc-admin` | Pendiente |
| 7 | 1-12 feb | Green IT: automatización y telemetría durante al menos 1 semana | Informe con datos reales de `telemetria.csv` | Pendiente |
| 8 | 8-19 feb | Cierre: actualizar Tareas 6-13, capturas, memoria final y presentación | Entrega | Pendiente |

> Las prácticas FCT empiezan a finales de febrero de 2027: el objetivo es cerrar la fase 8 antes.

## Tarjetas para GitHub Projects

Cada fase puede crearse como una tarjeta (o *issue*) en el tablero del proyecto, con la prueba
de cierre como criterio de aceptación.

## Notas de la sesión del 10/12/2026

- `nc-fw` tiene 1 GB de RAM temporalmente: con 512 MB el instalador de Debian entra en modo «poca memoria» y solo funciona en inglés. Volver a 512 MB al terminar las instalaciones.
- La configuración inicial se hace desde la consola del instalador (Alt+F2, `chroot /target`), como root y sin contraseñas, con `f.sh` (firewall) y `a.sh` (bastión) de la raíz del repositorio.
