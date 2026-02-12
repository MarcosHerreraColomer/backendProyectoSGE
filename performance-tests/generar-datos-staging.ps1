# Script simple para generar datos de staging en PowerShell
# Uso: .\generar-datos-staging.ps1

param(
    [string]$MySQLUser = "sge",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging"
)

Write-Host "=========================================="
Write-Host "Generación de Datos de Staging"
Write-Host "=========================================="
Write-Host ""

# Solicitar contraseña si no se proporcionó
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contraseña MySQL para usuario '$MySQLUser'" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

Write-Host "Generando datos en base de datos: $Database" -ForegroundColor Cyan
Write-Host "Esto creará:" -ForegroundColor Yellow
Write-Host "  - 100 usuarios de prueba"
Write-Host "  - 100,000 proyectos"
Write-Host "  - ~400,000 keywords"
Write-Host ""
Write-Host "⏳ Esto puede tardar 5-15 minutos..." -ForegroundColor Yellow
Write-Host ""

try {
    # Configurar variable de entorno para MySQL
    $env:MYSQL_PWD = $MySQLPassword
    
    # Ejecutar script SQL usando Get-Content y pipe
    Get-Content "performance-tests/generate-test-data.sql" | mysql -u $MySQLUser $Database
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Datos generados exitosamente!" -ForegroundColor Green
        Write-Host ""
        Write-Host "Verificando datos generados..." -ForegroundColor Cyan
        
        # Verificar cantidad de proyectos
        $proyectos = mysql -u $MySQLUser $Database -e "SELECT COUNT(*) as total FROM projects;" 2>&1 | Select-String -Pattern "\d+" | Select-Object -First 1
        if ($proyectos) {
            Write-Host "   ✅ Proyectos: $proyectos" -ForegroundColor Green
        }
        
        # Verificar cantidad de usuarios
        $usuarios = mysql -u $MySQLUser $Database -e "SELECT COUNT(*) as total FROM users;" 2>&1 | Select-String -Pattern "\d+" | Select-Object -First 1
        if ($usuarios) {
            Write-Host "   ✅ Usuarios: $usuarios" -ForegroundColor Green
        }
        
        Write-Host ""
        Write-Host "=========================================="
        Write-Host "✅ Configuración de datos completada!" -ForegroundColor Green
        Write-Host "=========================================="
    } else {
        Write-Host ""
        Write-Host "❌ Error al generar datos. Código de salida: $LASTEXITCODE" -ForegroundColor Red
        Write-Host ""
        Write-Host "Verifica:" -ForegroundColor Yellow
        Write-Host "  - Que MySQL está corriendo"
        Write-Host "  - Que la base de datos '$Database' existe"
        Write-Host "  - Que el usuario '$MySQLUser' tiene permisos"
    }
} catch {
    Write-Host ""
    Write-Host "❌ Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Ejecuta manualmente:" -ForegroundColor Yellow
    Write-Host "  Get-Content performance-tests/generate-test-data.sql | mysql -u $MySQLUser -p $Database" -ForegroundColor Yellow
} finally {
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
