# Script para encontrar la ruta de MySQL en Windows
# Uso: .\encontrar-mysql.ps1

$mysqlPaths = @(
    "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe",
    "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe",
    "C:\Program Files\MySQL\MySQL Server 5.7\bin\mysql.exe",
    "C:\xampp\mysql\bin\mysql.exe",
    "C:\wamp64\bin\mysql\mysql8.0.27\bin\mysql.exe",
    "C:\wamp\bin\mysql\mysql8.0.27\bin\mysql.exe",
    "$env:ProgramFiles\MySQL\MySQL Server 8.0\bin\mysql.exe",
    "$env:ProgramFiles\MySQL\MySQL Server 8.4\bin\mysql.exe",
    "$env:ProgramFiles\MySQL\MySQL Server 5.7\bin\mysql.exe"
)

Write-Host "Buscando MySQL..." -ForegroundColor Cyan

foreach ($path in $mysqlPaths) {
    if (Test-Path $path) {
        Write-Host "Encontrado: $path" -ForegroundColor Green
        return $path
    }
}

# Buscar en PATH
$mysqlInPath = Get-Command mysql -ErrorAction SilentlyContinue
if ($mysqlInPath) {
    Write-Host "Encontrado en PATH: $($mysqlInPath.Source)" -ForegroundColor Green
    return $mysqlInPath.Source
}

Write-Host "MySQL no encontrado en ubicaciones comunes" -ForegroundColor Red
Write-Host ""
Write-Host "Ubicaciones verificadas:" -ForegroundColor Yellow
foreach ($path in $mysqlPaths) {
    Write-Host "  - $path" -ForegroundColor Gray
}

return $null
