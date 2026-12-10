<#
  Nodo Cero - Prepara el laboratorio en el disco externo:
    1) Descarga la ISO netinst de Debian 13.8.0 (si no esta) y verifica su SHA256.
    2) Crea las VMs nc-fw, nc-admin y nc-srv01 con crear_vms.ps1.
  Se ejecuta desde 1_PREPARAR_LABORATORIO.bat (doble clic).
#>
$ErrorActionPreference = "Stop"
Start-Transcript -Path (Join-Path $PSScriptRoot "preparar_laboratorio.log") -Force | Out-Null
$Base   = $PSScriptRoot
$IsoDir = Join-Path $Base "ISO"
$VmDir  = Join-Path $Base "VMs"
$IsoNom = "debian-13.8.0-amd64-netinst.iso"
$Iso    = Join-Path $IsoDir $IsoNom
$Url    = "https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/$IsoNom"
$Sha    = "3770c7a54890f7574a68a8b402e553806a81d6bccfb379554caad3a9a857931e"

New-Item -ItemType Directory -Force -Path $IsoDir, $VmDir | Out-Null

function Hash-Ok { (Test-Path $Iso) -and ((Get-FileHash $Iso -Algorithm SHA256).Hash.ToLower() -eq $Sha) }

if (Hash-Ok) {
    Write-Host "ISO ya descargada y verificada."
} else {
    Write-Host "Descargando $IsoNom (unos 750 MB) ..."
    & curl.exe -L --fail --progress-bar -o $Iso $Url
    if ($LASTEXITCODE -ne 0) { throw "Fallo la descarga" }
    if (-not (Hash-Ok)) { throw "La suma SHA256 no coincide: ISO danada, borrala y repite" }
    Write-Host "ISO verificada (SHA256 correcto)."
}

& (Join-Path $Base "crear_vms.ps1") -RutaVMs $VmDir -IsoDebian $Iso

Write-Host ""
Write-Host "LISTO. Vuelve al chat con Claude."
Stop-Transcript | Out-Null
