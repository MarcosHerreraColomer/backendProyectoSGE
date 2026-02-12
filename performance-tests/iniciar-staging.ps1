# Script para iniciar la aplicación Spring Boot en modo staging
# Uso: .\iniciar-staging.ps1

Write-Host "=========================================="
Write-Host "Iniciando aplicación en modo STAGING"
Write-Host "=========================================="
Write-Host ""

# Cambiar al directorio raíz del proyecto (donde está pom.xml)
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptPath

# Verificar que existe pom.xml
if (-not (Test-Path (Join-Path $projectRoot "pom.xml"))) {
    Write-Host "❌ Error: No se encuentra pom.xml en $projectRoot" -ForegroundColor Red
    Write-Host "Ejecuta este script desde el directorio performance-tests o desde la raíz del proyecto" -ForegroundColor Yellow
    exit 1
}

Set-Location $projectRoot
Write-Host "Directorio de trabajo: $projectRoot" -ForegroundColor Gray
Write-Host ""

# Configurar variable de entorno para staging
$env:SPRING_PROFILES_ACTIVE = 'staging'

Write-Host "Perfil activo: staging" -ForegroundColor Green
Write-Host "Base de datos: gestion_documental_staging" -ForegroundColor Cyan
Write-Host ""
Write-Host "Iniciando aplicación..." -ForegroundColor Yellow
Write-Host "Presiona Ctrl+C para detener" -ForegroundColor Gray
Write-Host ""

# Ejecutar Maven
mvn spring-boot:run
