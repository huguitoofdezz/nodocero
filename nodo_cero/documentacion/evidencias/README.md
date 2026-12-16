# Evidencias

Guardar aquí solo las capturas necesarias para acreditar cada fase. Nombre recomendado:
`faseN_descripcion.png` (por ejemplo `fase1_nc-fw_curl_debian.png`).

| Fase | Captura | Qué debe verse |
|---|---|---|
| 1 | `fase1_virtualbox_vms.png` | Las 3 VMs en VirtualBox con su RAM y la ruta del disco externo |
| 1 | `fase1_nc-fw_red.png` | `ip -br a` y `ip route` en `nc-fw` |
| 1 | `fase1_nc-fw_curl_debian.png` | `curl -I https://deb.debian.org` con `HTTP/2 200` |
| 2 | `fase2_ssh_bastion.png` | `ssh -p 2222 hugo@127.0.0.1` desde Windows y salto a `nc-srv01` |
| 3 | `fase3_ansible_site.png` | Resumen `PLAY RECAP` sin errores (`failed=0`) |
| 3 | `fase3_nft_ruleset.png` | `sudo nft list ruleset` en `nc-fw` |
| 3 | `fase3_prueba_firewall.png` | Una conexión permitida y una denegada (p. ej. usuarios → admin) |
| 4 | `fase4_web.png` y `fase4_nextcloud.png` | Navegador de Windows en `https://127.0.0.1:8443` y `:8444` |
| 4 | `fase4_docker_ps.png` | `docker ps` en `nc-srv01` |
| 5 | `fase5_grafana.png` | Panel con métricas de las 3 VMs |
| 6 | `fase6_copias.png` | Archivos de copia y `sha256sum -c` correcto en `nc-admin` |
| 6 | `fase6_restauracion.png` | Restauración probada |
| 7 | `fase7_green_parar.png` | Contenedores parados por el temporizador y registro en `green_eventos.csv` |
| 7 | `fase7_informe.png` | Salida de `nodocero-informe-green.py` |

## Capturas guardadas

- `fase4_web_corporativa_8443.png`: web corporativa servida por Nginx en `nc-srv01`, vista desde Windows (16/12/2026).
- `fase4_nextcloud_login_8444.png`: pantalla de acceso de Nextcloud a través del proxy inverso (16/12/2026).
- `fase5_grafana_3_equipos.png`: panel de Grafana aprovisionado por Ansible con las 3 VMs en marcha (16/12/2026). Conviene repetir la captura tras unas horas de datos.
- `fase6_prueba_restauracion.jpg`: prueba de restauración desde la copia de `nc-admin` a un MySQL temporal; 139 tablas, 1 usuario y 78 ficheros iguales que en producción; importación en 14 s (16/12/2026).
- `fase3_matriz_firewall.jpg`: matriz de pruebas del firewall (`scripts/pruebas/matriz_firewall.sh`) tras cargar las reglas definitivas en `nc-fw`: 9 correctas, 0 fallos (16/12/2026).
