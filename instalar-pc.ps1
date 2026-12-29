# Prepara esta PC para verla y controlarla desde la MacBook.
# Instala Sunshine (video) y Tailscale (conexion privada desde cualquier WiFi).
# Se puede ejecutar varias veces sin problema.
$ErrorActionPreference = 'Stop'

$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Pidiendo permiso de administrador...'
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoExit -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    return
}

function Install-Package2([string]$Id, [string]$Exe) {
    if (Test-Path $Exe) { Write-Host "$Id ya esta instalado."; return }
    Write-Host "Instalando $Id..."
    winget install --id $Id --exact --source winget --accept-package-agreements --accept-source-agreements
    if (-not (Test-Path $Exe)) { throw "No se encontro $Exe despues de instalar $Id (codigo $LASTEXITCODE)." }
}

$sunDir = Join-Path $env:ProgramFiles 'Sunshine'
$sunExe = Join-Path $sunDir 'sunshine.exe'
$tsExe  = Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'

Install-Package2 'LizardByte.Sunshine' $sunExe
Install-Package2 'Tailscale.Tailscale' $tsExe

# --- Configuracion de Sunshine: solo cambia estas claves y conserva las demas ---
$settings = [ordered]@{
    origin_web_ui_allowed = 'pc'   # el panel solo se abre desde esta PC
    upnp                  = 'disabled'  # no abre puertos del router
    lan_encryption_mode   = '1'
    wan_encryption_mode   = '2'
    # Cmd izquierdo de la Mac = Ctrl. Cmd derecho sigue siendo la tecla Windows.
    keybindings           = '[0x10, 0xA0, 0x11, 0xA2, 0x12, 0xA4, 0x5B, 0xA2]'
}
$conf = Join-Path $sunDir 'config\sunshine.conf'
New-Item -ItemType Directory -Force (Split-Path $conf) | Out-Null
$text = ''
if (Test-Path $conf) {
    $text = [string][IO.File]::ReadAllText($conf)
    if (-not (Test-Path "$conf.original")) { Copy-Item $conf "$conf.original" }
}
foreach ($k in $settings.Keys) {
    # El valor puede ser una lista [ ... ] de varias lineas
    $text = [regex]::Replace($text, "(?m)^[ \t]*$k[ \t]*=[ \t]*(\[[^\]]*\]|[^\r\n]*)[ \t]*(\r?\n|\z)", '')
}
$text = $text.TrimEnd()
if ($text) { $text += "`r`n" }
foreach ($k in $settings.Keys) { $text += "$k = $($settings[$k])`r`n" }
[IO.File]::WriteAllText($conf, $text, (New-Object Text.UTF8Encoding $false))

# --- Firewall: solo la red local y Tailscale pueden llegar a Sunshine ---
Get-NetFirewallApplicationFilter -Program $sunExe -ErrorAction SilentlyContinue |
    Get-NetFirewallRule | Where-Object { $_.Direction -eq 'Inbound' -and $_.Action -eq 'Allow' } |
    Remove-NetFirewallRule
foreach ($p in 'TCP', 'UDP') {
    New-NetFirewallRule -DisplayName "Sunshine privado ($p)" -Direction Inbound -Action Allow `
        -Program $sunExe -Protocol $p -RemoteAddress @('LocalSubnet', '100.64.0.0/10') | Out-Null
}

# La app de la Mac mide la latencia con ping, solo a traves de Tailscale
Get-NetFirewallRule -DisplayName 'Mi PC - ping Tailscale' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName 'Mi PC - ping Tailscale' -Direction Inbound -Action Allow `
    -Protocol ICMPv4 -IcmpType 8 -RemoteAddress '100.64.0.0/10' | Out-Null

$svc = Get-Service | Where-Object { $_.Name -eq 'SunshineService' -or $_.DisplayName -like 'Sunshine*' } | Select-Object -First 1
if (-not $svc) { throw 'Sunshine se instalo, pero no se encontro su servicio.' }
Set-Service $svc.Name -StartupType Automatic
Restart-Service $svc.Name

# --- Tailscale: --unattended lo mantiene activo aunque nadie haya iniciado sesion ---
Write-Host 'Si se abre el navegador, inicia sesion en Tailscale. Usa la misma cuenta en la Mac.'
& $tsExe up --unattended
if ($LASTEXITCODE -ne 0) { throw 'Tailscale no termino de conectar. Vuelve a ejecutar este script.' }
$ip = (& $tsExe ip -4 | Select-Object -First 1).Trim()

Write-Host ''
Write-Host 'LISTO EN LA PC' -ForegroundColor Green
Write-Host "IP para la Mac: $ip" -ForegroundColor Cyan
Write-Host 'Se abre el panel local de Sunshine: crea ahi tu usuario y contrasena.'
Write-Host '(El navegador avisa del certificado porque el panel es de tu propia PC.)'
Start-Process 'https://localhost:47990'
