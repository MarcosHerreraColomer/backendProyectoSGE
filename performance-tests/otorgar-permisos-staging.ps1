# Script para otorgar permisos al usuario sge en la base de datos de staging
# Uso: .\otorgar-permisos-staging.ps1

param(
    [string]$MySQLUser = "root",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging",
    [string]$TargetUser = "sge"
)

Write-Host "=========================================="
Write-Host "Otorgar Permisos de Staging"
Write-Host "=========================================="
Write-Host ""

# Solicitar contraseña si no se proporcionó
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contraseña MySQL para usuario '$MySQLUser' (administrador)" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

Write-Host "Otorgando permisos a usuario '$TargetUser' en base de datos '$Database'..." -ForegroundColor Cyan
Write-Host ""

try {
    # Configurar variable de entorno para MySQL
    $env:MYSQL_PWD = $MySQLPassword
    
    # Ejecutar comandos SQL
    $sqlCommands = @"
GRANT ALL PRIVILEGES ON $Database.* TO '$TargetUser'@'localhost';
FLUSH PRIVILEGES;
SHOW GRANTS FOR '$TargetUser'@'localhost';
"@
    
    $sqlCommands | mysql -u $MySQLUser
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Permisos otorgados exitosamente!" -ForegroundColor Green
        Write-Host ""
        Write-Host "El usuario '$TargetUser' ahora tiene acceso completo a '$Database'" -ForegroundColor Cyan
    } else {
        Write-Host ""
        Write-Host "❌ Error al otorgar permisos. Código de salida: $LASTEXITCODE" -ForegroundColor Red
    }
} catch {
    Write-Host ""
    Write-Host "❌ Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Ejecuta manualmente en MySQL:" -ForegroundColor Yellow
    Write-Host "  GRANT ALL PRIVILEGES ON $Database.* TO '$TargetUser'@'localhost';" -ForegroundColor White
    Write-Host "  FLUSH PRIVILEGES;" -ForegroundColor White
} finally {
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
