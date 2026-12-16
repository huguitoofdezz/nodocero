# Roadmap de implantación (Tarea 14)

Plan **estimado** desde el 10/12/2026. Cada fase termina cuando sus pruebas están superadas y
las evidencias guardadas en `documentacion/evidencias/` (ver [lista de evidencias](evidencias/README.md)).

Como las VMs están en el disco externo, las semanas de vacaciones pueden aprovecharse en casa.

| Fase | Semana | Trabajo | Prueba de cierre | Estado |
|---|---|---|---|---|
| 0 | 10-12 dic | Rediseño, actualización del repositorio y de la documentación | Repositorio actualizado en GitHub | **Hecho** (10/12) |
| 1 | 10-18 dic | Crear las 3 VMs en el disco externo; instalar Debian 13 en `nc-fw`; red básica y NAT | Desde `nc-fw`: `curl -I https://deb.debian.org` devuelve 200 | **Hecho** (10/12) |
| 2 | 14-22 dic | Instalar Debian en `nc-admin` y `nc-srv01` con IP fija; SSH con claves desde el bastión | `ssh nc-srv01` desde `nc-admin` sin contraseña | **Hecho** (16/12) |
| 3 | Navidad (opcional) / 8-15 ene | Ansible: roles `base`, `seguridad`, `firewall` | Matriz de pruebas del firewall (apartado 3.4 del rediseño) | **Hecho** (16/12): roles aplicados; reglas definitivas cargadas en `nc-fw`; matriz de pruebas 9/9 correctas (`scripts/pruebas/matriz_firewall.sh`). Pendiente: pruebas desde la VLAN de usuarios cuando exista un cliente |
| 4 | 11-22 ene | Docker en `nc-srv01`; Nginx + MySQL + Nextcloud | Acceso a `https://127.0.0.1:8443` y `:8444` desde Windows | **Hecho** (16/12): contenedores arriba, MySQL `healthy` en 2 min; `curl` desde `nc-admin`: 8443 → 200, 8444 → 302 a `/login` de Nextcloud. Comprobado desde Chrome en Windows tras importar el certificado del laboratorio en el almacén del usuario (capturas en `evidencias/`) |
| 5 | 18-29 ene | Monitorización: node_exporter, Prometheus, Grafana | Panel con las 3 VMs en `https://127.0.0.1:8445` | **Hecho** (16/12): panel «Nodo Cero - Equipos del laboratorio» aprovisionado; las 3 VMs en marcha |
| 6 | 25 ene-5 feb | Copias de seguridad y **prueba de restauración** | Restaurar la base de datos de Nextcloud desde la copia de `nc-admin` | **Hecho** (16/12): copia de 329 MB en `nc-srv01` y en `nc-admin` con SHA256; restauración en un MySQL temporal idéntica a producción (`nodocero-probar-restauracion.sh`) |
| 7 | 1-12 feb | Green IT: automatización y telemetría durante al menos 1 semana | Informe con datos reales de `telemetria.csv` | **En curso** (16/12): telemetría cada 5 min desde las 18:45; parada de no críticos a las 20:00 y arranque persistente; falta acumular 1 semana y generar el informe |
| 8 | 8-19 feb | Cierre: actualizar Tareas 6-13, capturas, memoria final y presentación | Entrega | Pendiente |

> Las prácticas FCT empiezan a finales de febrero de 2027: el objetivo es cerrar la fase 8 antes.

## Tarjetas para GitHub Projects

Cada fase puede crearse como una tarjeta (o *issue*) en el tablero del proyecto, con la prueba
de cierre como criterio de aceptación.

## Notas de la sesión del 10/12/2026

- `nc-fw` tiene 1 GB de RAM temporalmente: con 512 MB el instalador de Debian entra en modo «poca memoria» y solo funciona en inglés. Volver a 512 MB al terminar las instalaciones.
- La configuración inicial se hace desde la consola del instalador (Alt+F2, `chroot /target`), como root y sin contraseñas, con `f.sh` (firewall) y `a.sh` (bastión) de la raíz del repositorio.

## Notas de la sesión del 16/12/2026

- Causa de los bloqueos de `nc-srv01`: Hyper-V activo en el Windows de clase (VirtualBox en modo NEM). Con 2 vCPU, `mysqld` provocaba *soft lockups* de más de 200 s. Con **1 vCPU** la inicialización de MySQL pasó de 33 min (y bloqueos) a 2 min.
- Activada la caché de E/S del anfitrión en el controlador SATA de `nc-srv01` (`--hostiocache on`).
- Pila de servicios desplegada con Ansible (`--tags servicios`) sin errores.
- Monitorización desplegada: node_exporter en las 3 VMs, Prometheus y Grafana en `nc-srv01`. Corregido un fallo: `SIGHUP` durante el arranque mataba Prometheus (código 129); ahora se reinicia.
- Copias: primera copia manual (329 MB) traída a `nc-admin` y verificada; prueba de restauración correcta (139 tablas, 1 usuario, 78 ficheros; 14 s de importación).
- Green IT desplegado. Primera muestra de `telemetria.csv` (18:45): MySQL 542 MiB, Grafana 334 MiB, Nextcloud 228 MiB, Prometheus 49 MiB, Nginx 4 MiB; carga 0,38.
- Firewall: reglas definitivas cargadas en `nc-fw` y matriz de pruebas con 9 correctas y 0 fallos.
