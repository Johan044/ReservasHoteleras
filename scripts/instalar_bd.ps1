# Crea la base de datos y ejecuta los scripts SQL en orden (01 a 06).
# Uso (PowerShell, desde la raiz del proyecto):
#   .\scripts\instalar_bd.ps1                       # base reservas_hoteleras, usuario postgres
#   .\scripts\instalar_bd.ps1 -Base otra -Usuario postgres
# ATENCION: borra y vuelve a crear la base indicada. No usar sobre una base con datos reales.
param(
    [string]$Base = "reservas_hoteleras",
    [string]$Usuario = "postgres",
    [string]$Servidor = "localhost",
    [int]$Puerto = 5432
)
$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
if (-not (Get-Command psql -ErrorAction SilentlyContinue)) {
    Write-Error "No se encontro psql. Agregue la carpeta bin de PostgreSQL al PATH (por ejemplo C:\Program Files\PostgreSQL\16\bin)."
}
if (-not $env:PGPASSWORD) { $env:PGPASSWORD = Read-Host "Contrasena de $Usuario" }
$env:PGCLIENTENCODING = "UTF8"

Write-Host "Creando la base $Base ..."
psql -h $Servidor -p $Puerto -U $Usuario -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS $Base WITH (FORCE);" -c "CREATE DATABASE $Base;"

$scripts = "01_create.sql", "02_datos.sql", "03_procedimientos_triggers.sql",
           "04_vistas_indices.sql", "05_consultas_negocio.sql", "06_roles_permisos.sql"
foreach ($s in $scripts) {
    Write-Host "Ejecutando $s ..."
    psql -h $Servidor -p $Puerto -U $Usuario -d $Base -v ON_ERROR_STOP=1 -q -f (Join-Path $raiz "sql\$s")
    if ($LASTEXITCODE -ne 0) { Write-Error "Fallo $s" }
}
Write-Host "Base $Base instalada. Revise DB_NAME=$Base en el archivo .env"
