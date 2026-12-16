<#
  Nodo Cero - Creacion de las maquinas virtuales del laboratorio en VirtualBox (Windows).

  Crea nc-fw, nc-admin y nc-srv01 en la carpeta indicada (disco duro externo),
  con sus redes internas y el reenvio de puertos NAT. No usa virtualizacion anidada.

  Uso (PowerShell, sin permisos de administrador):
    powershell -ExecutionPolicy Bypass -File .\crear_vms.ps1 -RutaVMs "E:\NodoCero\VMs" -IsoDebian "E:\NodoCero\ISO\debian-13.x.x-amd64-netinst.iso"

  Quitar la ISO de todas las VMs cuando Debian ya este instalado:
    powershell -ExecutionPolicy Bypass -File .\crear_vms.ps1 -RutaVMs "E:\NodoCero\VMs" -QuitarIso
#>
param(
    [Parameter(Mandatory = $true)][string]$RutaVMs,
    [string]$IsoDebian,
    [switch]$QuitarIso
)

$ErrorActionPreference = "Stop"

$VBox = Join-Path $env:ProgramFiles "Oracle\VirtualBox\VBoxManage.exe"
if (-not (Test-Path $VBox)) { throw "No se encuentra VBoxManage en $VBox" }

function VBox {
    & $VBox @args
    if ($LASTEXITCODE -ne 0) { throw "Fallo: VBoxManage $($args -join ' ')" }
}

# Definicion del laboratorio (ver documentacion/00_rediseno_laboratorio.md)
$Vms = @(
    @{ Nombre = "nc-fw";    Cpus = 1; RamMB = 512;  DiscoMB = 8192 },
    @{ Nombre = "nc-admin"; Cpus = 1; RamMB = 1024; DiscoMB = 20480 },
    @{ Nombre = "nc-srv01"; Cpus = 2; RamMB = 4096; DiscoMB = 40960 }
)

$Registradas = (& $VBox list vms) -join "`n"

if ($QuitarIso) {
    foreach ($vm in $Vms) {
        if ($Registradas -match "`"$($vm.Nombre)`"") {
            VBox storageattach $vm.Nombre --storagectl SATA --port 1 --device 0 --type dvddrive --medium emptydrive
            VBox modifyvm $vm.Nombre --boot1 disk --boot2 none
            Write-Host "ISO retirada de $($vm.Nombre)"
        }
    }
    exit 0
}

if (-not $IsoDebian -or -not (Test-Path $IsoDebian)) { throw "Indica la ruta de la ISO de Debian 13 con -IsoDebian" }
New-Item -ItemType Directory -Force -Path $RutaVMs | Out-Null

# Opciones que cambian de nombre entre VirtualBox 6.1 y 7.x
$Version = (& $VBox --version)
$V7 = [int]($Version.Split(".")[0]) -ge 7
Write-Host "VirtualBox $Version"
if ($V7) { $Audio = @("--audio-enabled", "off"); $Usb = @("--usb-ohci", "off"); $Rtc = @("--rtc-use-utc", "on"); $Cable4 = "--cable-connected4" }
else     { $Audio = @("--audio", "none");        $Usb = @("--usb", "off");      $Rtc = @("--rtcuseutc", "on");   $Cable4 = "--cableconnected4" }

foreach ($vm in $Vms) {
    $n = $vm.Nombre
    if ($Registradas -match "`"$n`"") { Write-Host "$n ya existe, se omite."; continue }

    Write-Host "Creando $n ..."
    VBox createvm --name $n --ostype Debian_64 --basefolder $RutaVMs --register
    VBox modifyvm $n --cpus $vm.Cpus --memory $vm.RamMB --vram 16 --graphicscontroller vmsvga `
        --ioapic on --nested-hw-virt off --boot1 dvd --boot2 disk --boot3 none --boot4 none @Audio @Usb @Rtc

    # Redes
    switch ($n) {
        "nc-fw" {
            VBox modifyvm $n --nic1 nat `
                --nic2 intnet --intnet2 "nc-vlan20-servidores" `
                --nic3 intnet --intnet3 "nc-vlan40-admin" `
                --nic4 intnet --intnet4 "nc-vlan10-usuarios" $Cable4 off
            # Reenvio de puertos: anfitrion (solo 127.0.0.1) -> nc-fw
            VBox modifyvm $n --natpf1 "ssh-fw,tcp,127.0.0.1,2221,,22"
            VBox modifyvm $n --natpf1 "ssh-bastion,tcp,127.0.0.1,2222,,2222"
            VBox modifyvm $n --natpf1 "web,tcp,127.0.0.1,8443,,8443"
            VBox modifyvm $n --natpf1 "nextcloud,tcp,127.0.0.1,8444,,8444"
            VBox modifyvm $n --natpf1 "grafana,tcp,127.0.0.1,8445,,8445"
        }
        "nc-admin" { VBox modifyvm $n --nic1 intnet --intnet1 "nc-vlan40-admin" }
        "nc-srv01" { VBox modifyvm $n --nic1 intnet --intnet1 "nc-vlan20-servidores" }
    }

    # Almacenamiento: disco dinamico + ISO
    $Disco = Join-Path (Join-Path $RutaVMs $n) "$n.vdi"
    VBox storagectl $n --name SATA --add sata --controller IntelAhci --portcount 2 --bootable on --hostiocache on
    VBox createmedium disk --filename $Disco --size $vm.DiscoMB --format VDI --variant Standard
    VBox storageattach $n --storagectl SATA --port 0 --device 0 --type hdd --medium $Disco
    VBox storageattach $n --storagectl SATA --port 1 --device 0 --type dvddrive --medium $IsoDebian
}

Write-Host ""
Write-Host "Listo. Orden de instalacion: 1) nc-fw  2) nc-admin  3) nc-srv01"
Write-Host "Guia: documentacion/02_guia_fase1_virtualbox.md"
