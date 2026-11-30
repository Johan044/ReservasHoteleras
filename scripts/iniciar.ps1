# Arranca la aplicacion (API + interfaz) en http://localhost:8000
# Uso: .\scripts\iniciar.ps1   (desde la raiz del proyecto)
$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location $raiz

if (-not (Test-Path ".venv")) {
    Write-Host "Creando el entorno virtual .venv ..."
    python -m venv .venv
}
& .\.venv\Scripts\Activate.ps1
python -m pip install -q -r backend/requirements.txt
if (-not (Test-Path ".env")) {
    Copy-Item .env.example .env
    Write-Host "Se creo .env a partir de .env.example. Revise DB_NAME y DB_PASSWORD."
}
$puerto = (Select-String -Path .env -Pattern "^APP_PORT=(\d+)" | ForEach-Object { $_.Matches[0].Groups[1].Value })
if (-not $puerto) { $puerto = 8000 }
Write-Host "Interfaz: http://localhost:$puerto    Swagger: http://localhost:$puerto/docs"
python -m uvicorn backend.main:app --reload --port $puerto
