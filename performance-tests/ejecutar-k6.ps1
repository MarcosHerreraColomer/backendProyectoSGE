# Script helper para ejecutar k6 con la ruta completa
# Uso: .\ejecutar-k6.ps1 k6-smoke-test.js
#      .\ejecutar-k6.ps1 k6-baseline-test.js
#      etc.

param(
    [Parameter(Mandatory=$true)]
    [string]$TestScript,
    
    [string]$BaseUrl = "http://localhost:8080"
)

$k6Path = "C:\Program Files\k6\k6.exe"

if (-not (Test-Path $k6Path)) {
    Write-Host "ERROR: k6 no encontrado en $k6Path" -ForegroundColor Red
    Write-Host "Por favor, verifica la instalación de k6." -ForegroundColor Yellow
    exit 1
}

if (-not (Test-Path $TestScript)) {
    Write-Host "ERROR: El archivo de prueba '$TestScript' no existe." -ForegroundColor Red
    exit 1
}

Write-Host "Ejecutando: $TestScript" -ForegroundColor Green
Write-Host "Base URL: $BaseUrl" -ForegroundColor Cyan
Write-Host ""

# Ejecutar k6 con la ruta completa
& "$k6Path" run --env BASE_URL="$BaseUrl" $TestScript
