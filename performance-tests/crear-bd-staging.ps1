# Script simple para crear la base de datos de staging
# Uso: .\crear-bd-staging.ps1

param(
    [string]$MySQLUser = "root",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging"
)

Write-Host "=========================================="
Write-Host "Crear Base de Datos de Staging"
Write-Host "=========================================="
Write-Host ""

# Solicitar contraseña si no se proporcionó
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contraseña MySQL para usuario '$MySQLUser'" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

Write-Host "Creando base de datos: $Database" -ForegroundColor Cyan
Write-Host ""

try {
    # Configurar variable de entorno para MySQL
    $env:MYSQL_PWD = $MySQLPassword
    
    # Ejecutar script SQL usando Get-Content y pipe
    Get-Content "performance-tests/setup-staging-database.sql" | mysql -u $MySQLUser
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Base de datos '$Database' creada exitosamente!" -ForegroundColor Green
        Write-Host ""
        Write-Host "Próximo paso: Generar datos de prueba" -ForegroundColor Cyan
        Write-Host "  .\generar-datos-staging.ps1" -ForegroundColor Yellow
    } else {
        Write-Host "❌ Error al crear base de datos. Código de salida: $LASTEXITCODE" -ForegroundColor Red
        Write-Host ""
        Write-Host "Verifica:" -ForegroundColor Yellow
        Write-Host "  - Que MySQL está corriendo"
        Write-Host "  - Que el usuario '$MySQLUser' tiene permisos para crear bases de datos"
    }
} catch {
    Write-Host "❌ Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Ejecuta manualmente:" -ForegroundColor Yellow
    Write-Host "  Get-Content performance-tests/setup-staging-database.sql | mysql -u $MySQLUser -p" -ForegroundColor Yellow
} finally {
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
