# Guía fase 1 y 2 · Crear las VMs e instalar Debian 13

Objetivo: tener las 3 VMs instaladas en el disco externo, `nc-fw` dando salida a Internet y
SSH funcionando desde el PC de clase. Guarda las capturas indicadas en la
[lista de evidencias](evidencias/README.md).

## 1. Preparar el disco externo

1. Conecta el disco externo y mira qué letra tiene en Windows (en esta guía, `E:`).
2. Crea las carpetas `E:\NodoCero\VMs` y `E:\NodoCero\ISO`.
3. Descarga la ISO **netinst amd64** de Debian 13 desde <https://www.debian.org/distrib/netinst>
   y guárdala en `E:\NodoCero\ISO`.
4. (Recomendado) Comprueba la suma: en PowerShell, `Get-FileHash E:\NodoCero\ISO\debian-13*.iso`
   y compárala con el archivo `SHA256SUMS` de la misma página de descarga.

## 2. Crear las VMs

### Opción A · Con el script (recomendada)

**Más rápido:** copia la carpeta `virtualbox/` a `F:\Proyecto\NodoCero` y haz doble clic en `1_PREPARAR_LABORATORIO.bat`. Descarga la ISO de Debian 13.8.0, comprueba su SHA256 y crea las 3 VMs en la subcarpeta `VMs`.

A mano, en PowerShell:

1. Descarga el repositorio: en GitHub, botón **Code > Download ZIP**, y descomprímelo en `E:\NodoCero\repo`.
2. Abre PowerShell en `E:\NodoCero\repo\nodo_cero\virtualbox` y ejecuta (cambia el nombre de la ISO):

```powershell
powershell -ExecutionPolicy Bypass -File .\crear_vms.ps1 -RutaVMs "E:\NodoCero\VMs" -IsoDebian "E:\NodoCero\ISO\debian-13.x.x-amd64-netinst.iso"
```

3. Abre VirtualBox: deben aparecer `nc-fw`, `nc-admin` y `nc-srv01`.

### Opción B · A mano (solo si el script no funciona)

Para cada VM: *Máquina > Nueva*, Carpeta = `E:\NodoCero\VMs`, Tipo Linux, Versión Debian (64-bit),
**sin** instalación desatendida, con la RAM, CPU y disco de la tabla del rediseño (apartado 3.1).
Después, en *Configuración > Red*:

- `nc-fw`: Adaptador 1 **NAT**; Adaptador 2 **Red interna** `nc-vlan20-servidores`; Adaptador 3 **Red interna** `nc-vlan40-admin`.
  En Adaptador 1 > Avanzado > **Reenvío de puertos**, añade (IP anfitrión `127.0.0.1`, IP invitado vacía):
  `2221→22`, `2222→2222`, `8443→8443`, `8444→8444`, `8445→8445`, todas TCP.
- `nc-admin`: Adaptador 1 **Red interna** `nc-vlan40-admin`.
- `nc-srv01`: Adaptador 1 **Red interna** `nc-vlan20-servidores`.

En *Sistema > Procesador* deja **desmarcado** «Habilitar VT-x/AMD-V anidado».

📸 `fase1_virtualbox_vms.png`

## 3. Instalar Debian 13 en `nc-fw`

Inicia `nc-fw` y en el instalador elige **Install** (modo texto, consume menos). Pantalla por pantalla:

| Pantalla | Qué elegir |
|---|---|
| Idioma / País / Teclado | Español · España · Español |
| Interfaz de red primaria | **`enp0s3`** (la primera; es la NAT) |
| Nombre de la máquina | `nc-fw` |
| Nombre de dominio | `nodocero.lab` |
| Contraseña de root | **Déjala vacía** (dos veces). Así el usuario `hugo` tendrá `sudo` |
| Nombre completo | `Administrador Nodo Cero` |
| Nombre de usuario | `hugo` + una contraseña que recuerdes |
| Zona horaria | Península |
| Particionado | Guiado - utilizar todo el disco → el disco de 8 GB → Todos los ficheros en una partición → Finalizar → **Sí** |
| ¿Analizar otro medio? | No |
| Réplica | España → `deb.debian.org` · Proxy: vacío |
| Encuesta de uso (popularity-contest) | No |
| Selección de programas | **Desmarca** «Entorno de escritorio Debian» y «GNOME». **Marca solo** «servidor SSH» y «utilidades estándar del sistema» |
| Instalar GRUB | Sí → `/dev/sda` |
| Instalación completada | Continuar |

> Si la instalación tarda en «Descargando paquetes», es normal con el disco USB. No uses `ping`
> para concluir que no hay red: la prueba válida es `curl`.

## 4. Red inicial de `nc-fw`

Entra en la consola de `nc-fw` como `hugo` y ejecuta:

```bash
sudo apt update && sudo apt install -y curl
curl -fsSLO https://raw.githubusercontent.com/huguitoofdezz/nodocero/main/nodo_cero/scripts/bootstrap/nc-fw_red_inicial.sh
less nc-fw_red_inicial.sh          # revísalo antes de ejecutarlo (q para salir)
sudo bash nc-fw_red_inicial.sh
```

Al final debe mostrar `enp0s8` con 10.10.20.1, `enp0s9` con 10.10.40.1 y `HTTP/2 200`.

📸 `fase1_nc-fw_red.png` y `fase1_nc-fw_curl_debian.png`

Prueba el SSH desde Windows (PowerShell):

```powershell
ssh -p 2221 hugo@127.0.0.1
```

## 5. Instalar `nc-admin` y `nc-srv01` (fase 2)

El instalador es igual que en `nc-fw` salvo estos puntos:

| Pantalla | `nc-admin` | `nc-srv01` |
|---|---|---|
| Configuración automática falla (no hay DHCP) | **Continuar** → *Configurar la red manualmente* | Igual |
| Dirección IP | `10.10.40.10/24` | `10.10.20.10/24` |
| Pasarela | `10.10.40.1` | `10.10.20.1` |
| Servidores de nombres | `1.1.1.1 9.9.9.9` | `1.1.1.1 9.9.9.9` |
| Nombre de la máquina | `nc-admin` | `nc-srv01` |
| Particionado | Disco de 20 GB | Disco de 40 GB |

Cuando las tres estén instaladas, quita la ISO (desde la carpeta `virtualbox`):

```powershell
powershell -ExecutionPolicy Bypass -File .\crear_vms.ps1 -RutaVMs "E:\NodoCero\VMs" -QuitarIso
```

## 6. Preparar el bastión

Desde Windows entra en el bastión (el firewall redirige el puerto 2222 a `nc-admin`):

```powershell
ssh -p 2222 hugo@127.0.0.1
```

Y dentro de `nc-admin`:

```bash
sudo apt update && sudo apt install -y curl
curl -fsSLO https://raw.githubusercontent.com/huguitoofdezz/nodocero/main/nodo_cero/scripts/bootstrap/preparar_bastion.sh
sudo bash preparar_bastion.sh        # instala Ansible y Git y clona el repositorio
bash ~/nodocero/nodo_cero/scripts/bootstrap/repartir_claves.sh   # pide la contraseña de hugo una vez por equipo
ssh nc-srv01 hostname                # debe responder sin pedir contraseña
```

📸 `fase2_ssh_bastion.png`

## 7. Llevarse las VMs a casa

1. Apaga las VMs (`sudo poweroff`) y cierra VirtualBox antes de desconectar el disco.
2. En casa: VirtualBox > *Máquina > Añadir* y elige `E:\NodoCero\VMs\nc-fw\nc-fw.vbox` (y las otras dos).
3. Las redes internas y el reenvío de puertos van dentro de cada VM, así que funcionan igual.
