# Copia de seguridad completa diaria con pg_dump y retencion de 30 dias (RNF-06).
# Uso manual:   .\scripts\backup.ps1
# Programarla todos los dias a las 2:00 a. m. (PowerShell como administrador):
#   $accion = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-File `"$PWD\scripts\backup.ps1`""
#   Register-ScheduledTask -TaskName "Respaldo ReservasHoteleras" -Action $accion -Trigger (New-ScheduledTaskTrigger -Daily -At 2am)
# La contrasena se toma de PGPASSWORD o del archivo %APPDATA%\postgresql\pgpass.conf.
param(
    [string]$Base = "reservas_hoteleras",
    [string]$Usuario = "postgres",
    [string]$Servidor = "localhost",
    [int]$Puerto = 5432,
    [string]$Carpeta = (Join-Path (Split-Path -Parent $PSScriptRoot) "backups"),
    [int]$DiasRetencion = 30
)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $Carpeta | Out-Null
$archivo = Join-Path $Carpeta ("{0}_{1}.dump" -f $Base, (Get-Date -Format "yyyyMMdd_HHmmss"))

# -Fc: formato personalizado comprimido, se restaura con pg_restore
pg_dump -h $Servidor -p $Puerto -U $Usuario -Fc -d $Base -f $archivo
if ($LASTEXITCODE -ne 0) { Write-Error "pg_dump fallo" }
Write-Host "Respaldo creado: $archivo"

# Retencion: borra los respaldos con mas de $DiasRetencion dias
Get-ChildItem $Carpeta -Filter "$Base*.dump" |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$DiasRetencion) } |
    ForEach-Object { Remove-Item $_.FullName; Write-Host "Eliminado por antiguedad: $($_.Name)" }