# Script para ejecutar el script SQL completo (DDL + DML) de staging
# Uso: .\ejecutar-staging-completo.ps1

param(
    [string]$MySQLUser = "sge",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging"
)

Write-Host "=========================================="
Write-Host "Configuración Completa de Staging"
Write-Host "DDL (Estructura) + DML (Datos)"
Write-Host "=========================================="
Write-Host ""

# Solicitar contraseña si no se proporcionó
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contraseña MySQL para usuario '$MySQLUser'" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

Write-Host "Este script realizará:" -ForegroundColor Cyan
Write-Host "  1. Crear base de datos: $Database" -ForegroundColor Yellow
Write-Host "  2. Crear todas las tablas (DDL)" -ForegroundColor Yellow
Write-Host "  3. Insertar datos de prueba:" -ForegroundColor Yellow
Write-Host "     - 4 roles" -ForegroundColor White
Write-Host "     - 101 usuarios (100 + integrationuser)" -ForegroundColor White
Write-Host "     - 100,000 proyectos" -ForegroundColor White
Write-Host "     - ~400,000 keywords" -ForegroundColor White
Write-Host "     - ~200,000 metadatos de documentos" -ForegroundColor White
Write-Host ""
Write-Host "⏳ Tiempo estimado: 5-15 minutos" -ForegroundColor Yellow
Write-Host "💾 Espacio requerido: ~500MB - 1GB" -ForegroundColor Yellow
Write-Host ""

$confirmar = Read-Host "¿Continuar? (s/n)"
if ($confirmar -ne "s" -and $confirmar -ne "S") {
    Write-Host "Operación cancelada." -ForegroundColor Yellow
    exit
}

Write-Host ""
Write-Host "Ejecutando script SQL completo..." -ForegroundColor Cyan
Write-Host ""

try {
    # Configurar variable de entorno para MySQL
    $env:MYSQL_PWD = $MySQLPassword
    
    # Ejecutar script SQL completo
    $scriptPath = "performance-tests/staging-completo-ddl-dml.sql"
    
    if (-not (Test-Path $scriptPath)) {
        Write-Host "❌ Error: No se encuentra el archivo $scriptPath" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "Leyendo script SQL..." -ForegroundColor Gray
    Get-Content $scriptPath | mysql -u $MySQLUser 2>&1 | ForEach-Object {
        if ($_ -match "ERROR" -or $_ -match "error") {
            Write-Host $_ -ForegroundColor Red
        } elseif ($_ -match "Query OK" -or $_ -match "affected") {
            Write-Host $_ -ForegroundColor Green
        } else {
            Write-Host $_
        }
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "=========================================="
        Write-Host "✅ Script ejecutado exitosamente!" -ForegroundColor Green
        Write-Host "=========================================="
        Write-Host ""
        
        # Verificar datos insertados
        Write-Host "Verificando datos insertados..." -ForegroundColor Cyan
        
        $stats = mysql -u $MySQLUser $Database -e "
            SELECT 'Roles' as tabla, COUNT(*) as cantidad FROM roles
            UNION ALL SELECT 'Usuarios', COUNT(*) FROM users
            UNION ALL SELECT 'Proyectos', COUNT(*) FROM projects
            UNION ALL SELECT 'Keywords', COUNT(*) FROM project_keywords
            UNION ALL SELECT 'Metadatos', COUNT(*) FROM document_metadata;
        " 2>&1
        
        Write-Host $stats
        
        Write-Host ""
        Write-Host "Próximos pasos:" -ForegroundColor Cyan
        Write-Host "1. Iniciar aplicación con perfil staging:" -ForegroundColor Yellow
        Write-Host "   mvn spring-boot:run -Dspring-boot.run.profiles=staging" -ForegroundColor White
        Write-Host ""
        Write-Host "2. Ejecutar pruebas de rendimiento:" -ForegroundColor Yellow
        Write-Host "   cd performance-tests" -ForegroundColor White
        Write-Host "   k6 run k6-smoke-test.js" -ForegroundColor White
        
    } else {
        Write-Host ""
        Write-Host "❌ Error al ejecutar script. Código de salida: $LASTEXITCODE" -ForegroundColor Red
        Write-Host ""
        Write-Host "Verifica:" -ForegroundColor Yellow
        Write-Host "  - Que MySQL está corriendo"
        Write-Host "  - Que el usuario '$MySQLUser' tiene permisos"
        Write-Host "  - Los logs de error arriba"
    }
} catch {
    Write-Host ""
    Write-Host "❌ Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Ejecuta manualmente:" -ForegroundColor Yellow
    Write-Host "  Get-Content performance-tests/staging-completo-ddl-dml.sql | mysql -u $MySQLUser -p" -ForegroundColor White
} finally {
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
