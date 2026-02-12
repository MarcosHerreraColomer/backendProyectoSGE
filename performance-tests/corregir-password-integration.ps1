# Script para corregir el password del usuario integrationuser
# El hash debe tener el prefijo $2a$ para que Spring Security lo reconozca correctamente
# Uso: .\corregir-password-integration.ps1

param(
    [string]$MySQLUser = "sge",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging"
)

Write-Host "=== Corregir Password de integrationuser ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Este script actualiza el hash de contraseña para que tenga el prefijo correcto `$2a`" -ForegroundColor Yellow
Write-Host ""

# Solicitar contraseña si no se proporciona
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contrasena MySQL para usuario '$MySQLUser'" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

# Hash correcto con prefijo $2a$
$correctPasswordHash = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy'

# SQL para corregir el password
$sqlScript = @"
USE $Database;

-- Ver estado actual
SELECT 'ESTADO ACTUAL:' as estado;
SELECT 
    id,
    username,
    LEFT(password, 10) as password_prefijo,
    LENGTH(password) as password_length,
    email,
    role_id
FROM users 
WHERE username = 'integrationuser';

-- Actualizar con el hash correcto
UPDATE users 
SET password = '$correctPasswordHash'
WHERE username = 'integrationuser';

-- Verificar que se actualizó correctamente
SELECT 'ESTADO DESPUES DE ACTUALIZAR:' as estado;
SELECT 
    id,
    username,
    LEFT(password, 10) as password_prefijo,
    LENGTH(password) as password_length,
    CASE 
        WHEN password = '$correctPasswordHash' 
        THEN 'Password correcto (tiene prefijo `$2a`)' 
        ELSE 'Password incorrecto' 
    END as password_status,
    email,
    role_id
FROM users 
WHERE username = 'integrationuser';
"@

# Guardar SQL en archivo temporal
$tempSqlFile = [System.IO.Path]::GetTempFileName() + ".sql"
$sqlScript | Out-File -FilePath $tempSqlFile -Encoding UTF8

Write-Host "Ejecutando script SQL..." -ForegroundColor Yellow
Write-Host ""

try {
    # Configurar variable de entorno para contraseña MySQL
    $env:MYSQL_PWD = $MySQLPassword
    
    # Ejecutar MySQL
    $result = & mysql -u $MySQLUser $Database -e "source $tempSqlFile" 2>&1
    
    Write-Host $result
    
    Write-Host ""
    Write-Host "=== Password corregido exitosamente ===" -ForegroundColor Green
    Write-Host ""
    Write-Host "Ahora puedes probar el login:" -ForegroundColor Cyan
    Write-Host "  .\verificar-login.ps1" -ForegroundColor Yellow
    
} catch {
    Write-Host "ERROR al ejecutar MySQL:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    Write-Host "Intenta ejecutar manualmente:" -ForegroundColor Yellow
    Write-Host "  mysql -u $MySQLUser -p $Database" -ForegroundColor Yellow
    Write-Host "  Luego ejecuta: source $tempSqlFile" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "O usa el archivo SQL directamente:" -ForegroundColor Yellow
    Write-Host "  mysql -u $MySQLUser -p $Database < corregir-password-integration.sql" -ForegroundColor Yellow
} finally {
    # Limpiar archivo temporal
    if (Test-Path $tempSqlFile) {
        Remove-Item $tempSqlFile -Force
    }
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
