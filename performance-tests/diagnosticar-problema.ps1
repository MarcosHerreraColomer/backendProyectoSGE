# Script para diagnosticar el problema de login SIN modificar nada
# Uso: .\diagnosticar-problema.ps1

param(
    [string]$MySQLUser = "sge",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging"
)

Write-Host "=== Diagnostico del Problema de Login ===" -ForegroundColor Cyan
Write-Host "Este script SOLO verifica, NO modifica nada" -ForegroundColor Yellow
Write-Host ""

# Solicitar contraseña si no se proporciona
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contrasena MySQL para usuario '$MySQLUser'" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

# SQL para verificar sin modificar
$sqlScript = @"
USE $Database;

-- Verificar si el usuario existe
SELECT '=== VERIFICACION DE USUARIO ===' as seccion;
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id,
    u.password as password_hash_completo,
    LEFT(u.password, 10) as password_prefijo,
    LENGTH(u.password) as password_length,
    CASE 
        WHEN u.password LIKE '`$10`$%' THEN 'Hash sin prefijo `$2a`$ (PROBLEMA: Spring Security requiere `$2a`$ o `$2b`$)'
        WHEN u.password LIKE '`$2a`$10`$%' THEN 'Hash con prefijo `$2a`$ (CORRECTO)'
        WHEN u.password LIKE '`$2b`$10`$%' THEN 'Hash con prefijo `$2b`$ (CORRECTO)'
        WHEN u.password LIKE '`$2y`$10`$%' THEN 'Hash con prefijo `$2y`$ (CORRECTO)'
        ELSE 'Formato desconocido'
    END as formato_hash,
    CASE 
        WHEN u.password LIKE '`$10`$%' THEN 'REQUIERE CORRECCION'
        WHEN u.password LIKE '`$2a`$10`$%' THEN 'OK'
        WHEN u.password LIKE '`$2b`$10`$%' THEN 'OK'
        WHEN u.password LIKE '`$2y`$10`$%' THEN 'OK'
        ELSE 'VERIFICAR MANUALMENTE'
    END as estado
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'integrationuser';

-- Si no existe, mostrar información
SELECT '=== SI NO APARECE NADA ARRIBA, EL USUARIO NO EXISTE ===' as mensaje;

-- Mostrar total de usuarios
SELECT '=== TOTAL DE USUARIOS EN LA BASE DE DATOS ===' as seccion;
SELECT COUNT(*) as total_usuarios FROM users;

-- Mostrar algunos usuarios de ejemplo
SELECT '=== EJEMPLOS DE USUARIOS ===' as seccion;
SELECT username, email, role_id FROM users LIMIT 5;
"@

# Guardar SQL en archivo temporal
$tempSqlFile = [System.IO.Path]::GetTempFileName() + ".sql"
$sqlScript | Out-File -FilePath $tempSqlFile -Encoding UTF8

Write-Host "Ejecutando verificacion..." -ForegroundColor Yellow
Write-Host ""

try {
    # Configurar variable de entorno para contraseña MySQL
    $env:MYSQL_PWD = $MySQLPassword
    
    # Ejecutar MySQL
    $result = & mysql -u $MySQLUser $Database -e "source $tempSqlFile" 2>&1
    
    Write-Host $result
    
    Write-Host ""
    Write-Host "=== ANALISIS ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Si el hash tiene prefijo `$10`$ (sin `$2a`$):" -ForegroundColor Yellow
    Write-Host "  - Spring Security BCryptPasswordEncoder NO lo reconocera" -ForegroundColor Yellow
    Write-Host "  - Necesitas agregar el prefijo `$2a`$ manualmente" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Si el usuario NO existe:" -ForegroundColor Yellow
    Write-Host "  - Ejecuta: .\ejecutar-staging-completo.ps1" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Si el hash tiene prefijo `$2a`$ o `$2b`$:" -ForegroundColor Green
    Write-Host "  - El formato es correcto" -ForegroundColor Green
    Write-Host "  - El problema puede ser otro (rol, conexion, etc.)" -ForegroundColor Yellow
    
} catch {
    Write-Host "ERROR al ejecutar MySQL:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    Write-Host "Intenta ejecutar manualmente:" -ForegroundColor Yellow
    Write-Host "  mysql -u $MySQLUser -p $Database" -ForegroundColor Yellow
    Write-Host "  Luego ejecuta: source $tempSqlFile" -ForegroundColor Yellow
} finally {
    # Limpiar archivo temporal
    if (Test-Path $tempSqlFile) {
        Remove-Item $tempSqlFile -Force
    }
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}

Write-Host ""
Write-Host "=== Para probar el login despues de verificar ===" -ForegroundColor Cyan
Write-Host "  .\verificar-login.ps1" -ForegroundColor Yellow
