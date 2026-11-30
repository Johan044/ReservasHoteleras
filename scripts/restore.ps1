# Restaura un respaldo de pg_dump en una base NUEVA (no sobrescribe la original).
# Uso: .\scripts\restore.ps1 -Archivo backups\reservas_hoteleras_20261130_020000.dump -BaseDestino reservas_restaurada
# Despues compara el numero de reservas de la base original y la restaurada (RNF-06).
param(
    [Parameter(Mandatory = $true)][string]$Archivo,
    [string]$BaseDestino = "reservas_restaurada",
    [string]$BaseOriginal = "reservas_hoteleras",
    [string]$Usuario = "postgres",
    [string]$Servidor = "localhost",
    [int]$Puerto = 5432
)
$ErrorActionPreference = "Stop"
$inicio = Get-Date
psql -h $Servidor -p $Puerto -U $Usuario -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS $BaseDestino WITH (FORCE);" -c "CREATE DATABASE $BaseDestino;"
pg_restore -h $Servidor -p $Puerto -U $Usuario -d $BaseDestino $Archivo
if ($LASTEXITCODE -ne 0) { Write-Error "pg_restore fallo" }
$minutos = [math]::Round(((Get-Date) - $inicio).TotalMinutes, 2)
Write-Host "Restauracion terminada en $minutos minutos"
$q = "SELECT count(*) FROM reservas;"
$original = psql -h $Servidor -p $Puerto -U $Usuario -d $BaseOriginal -tA -c $q
$restaurada = psql -h $Servidor -p $Puerto -U $Usuario -d $BaseDestino -tA -c $q
Write-Host "Reservas en $BaseOriginal : $original"
Write-Host "Reservas en $BaseDestino : $restaurada"
if ($original -eq $restaurada) { Write-Host "OK: coinciden" } else { Write-Warning "No coinciden" }
