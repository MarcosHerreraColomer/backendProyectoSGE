# Script PowerShell para ejecutar todas las pruebas de rendimiento en secuencia
# Uso: .\run-all-tests.ps1 [BASE_URL]

param(
    [string]$BaseUrl = "http://localhost:8080"
)

$env:BASE_URL = $BaseUrl

Write-Host "=========================================="
Write-Host "Plan de Pruebas de Rendimiento"
Write-Host "Base URL: $BaseUrl"
Write-Host "=========================================="
Write-Host ""

Write-Host "1. Smoke Performance Test (5-10 min)..."
k6 run k6-smoke-test.js
Write-Host ""

Write-Host "2. Baseline Test (10-15 min)..."
k6 run k6-baseline-test.js
Write-Host ""

Write-Host "3. Load Test (20-30 min)..."
k6 run k6-load-test.js
Write-Host ""

Write-Host "4. Stress Test (15-30 min)..."
k6 run k6-stress-test.js
Write-Host ""

Write-Host "5. Spike Test (10-15 min)..."
k6 run k6-spike-test.js
Write-Host ""

$response = Read-Host "¿Ejecutar Soak Test (1-2 horas)? (s/n)"
if ($response -eq "s" -or $response -eq "S") {
    Write-Host "6. Soak Test (1-2 horas)..."
    k6 run k6-soak-test.js
    Write-Host ""
}

Write-Host "=========================================="
Write-Host "Todas las pruebas completadas"
Write-Host "=========================================="
