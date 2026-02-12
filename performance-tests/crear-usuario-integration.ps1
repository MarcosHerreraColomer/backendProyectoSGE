# Script para crear o actualizar el usuario integrationuser en la base de datos de staging
# Uso: .\crear-usuario-integration.ps1

param(
    [string]$MySQLUser = "sge",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging"
)

Write-Host "=== Crear/Actualizar Usuario integrationuser ===" -ForegroundColor Cyan
Write-Host ""

# Solicitar contraseña si no se proporciona
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contrasena MySQL para usuario '$MySQLUser'" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

# Hash de contraseña para "password"
# Este es el hash BCrypt para la contraseña "password"
$passwordHash = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy'

# SQL para crear/actualizar el usuario
$sqlScript = @"
USE $Database;

-- Verificar si el usuario existe
SELECT id, username, email, role_id FROM users WHERE username = 'integrationuser';

-- Crear o actualizar el usuario
-- Primero asegurarse de que existe el rol LECTURA (role_id = 3)
INSERT INTO roles (id, name) VALUES (3, 'LECTURA') 
ON DUPLICATE KEY UPDATE name = 'LECTURA';

-- Crear o actualizar el usuario integrationuser
INSERT INTO users (username, password, email, role_id)
VALUES ('integrationuser', '$passwordHash', 'integration@test.com', 3)
ON DUPLICATE KEY UPDATE 
    password = '$passwordHash',
    email = 'integration@test.com',
    role_id = 3;

-- Verificar que se creó/actualizó correctamente
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id,
    CASE 
        WHEN u.password = '$passwordHash' 
        THEN 'Password correcto' 
        ELSE 'Password incorrecto' 
    END as password_status
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'integrationuser';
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
    Write-Host "=== Usuario creado/actualizado exitosamente ===" -ForegroundColor Green
    Write-Host ""
    Write-Host "Ahora puedes probar el login:" -ForegroundColor Cyan
    Write-Host "  .\verificar-login.ps1" -ForegroundColor Yellow
    
} catch {
    Write-Host "ERROR al ejecutar MySQL:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    Write-Host "Intenta ejecutar manualmente:" -ForegroundColor Yellow
    Write-Host "  mysql -u $MySQLUser -p $Database" -ForegroundColor Yellow
    Write-Host "  Luego ejecuta el contenido de: $tempSqlFile" -ForegroundColor Yellow
} finally {
    # Limpiar archivo temporal
    if (Test-Path $tempSqlFile) {
        Remove-Item $tempSqlFile -Force
    }
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
