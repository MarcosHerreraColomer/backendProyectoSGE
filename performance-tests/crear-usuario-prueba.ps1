# Script completo para crear el usuario "prueba" con contraseña "prueba"
# Uso: .\crear-usuario-prueba.ps1

param(
    [string]$MySQLUser = "sge",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging",
    [string]$BaseUrl = "http://localhost:8080"
)

Write-Host "=== Crear Usuario 'prueba' con contrasena 'prueba' ===" -ForegroundColor Cyan
Write-Host ""

# Solicitar contraseña MySQL si no se proporciona
if ([string]::IsNullOrWhiteSpace($MySQLPassword)) {
    $securePassword = Read-Host "Contrasena MySQL para usuario '$MySQLUser'" -AsSecureString
    $MySQLPassword = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    )
}

# Paso 1: Generar hash BCrypt usando el endpoint de Spring Boot
Write-Host "Paso 1: Generando hash BCrypt..." -ForegroundColor Yellow
try {
    $body = @{
        password = "prueba"
    } | ConvertTo-Json

    $headers = @{
        "Content-Type" = "application/json"
    }

    $hashResponse = Invoke-WebRequest -Uri "$BaseUrl/api/auth/hash-password" -Method POST -Body $body -Headers $headers -UseBasicParsing -ErrorAction Stop
    $hashData = $hashResponse.Content | ConvertFrom-Json
    $passwordHash = $hashData.hash
    
    Write-Host "OK: Hash generado exitosamente" -ForegroundColor Green
    Write-Host "Hash: $passwordHash" -ForegroundColor Gray
    Write-Host ""
} catch {
    Write-Host "ERROR: No se pudo generar el hash" -ForegroundColor Red
    Write-Host "Detalles: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Asegurate de que la aplicacion Spring Boot este corriendo" -ForegroundColor Yellow
    Write-Host "Ejecuta: .\iniciar-staging.ps1" -ForegroundColor Yellow
    exit 1
}

# Paso 2: Crear el usuario en la base de datos
Write-Host "Paso 2: Creando usuario en la base de datos..." -ForegroundColor Yellow

$sqlScript = @"
USE $Database;

-- Asegurarse de que existen los roles
INSERT INTO roles (id, name) VALUES 
(1, 'ADMIN'),
(2, 'ESCRITURA'),
(3, 'LECTURA'),
(4, 'AUDITOR')
ON DUPLICATE KEY UPDATE name = VALUES(name);

-- Crear o actualizar el usuario "prueba"
INSERT INTO users (username, password, email, role_id)
VALUES ('prueba', '$passwordHash', 'prueba@test.com', 3)
ON DUPLICATE KEY UPDATE 
    password = '$passwordHash',
    email = 'prueba@test.com',
    role_id = 3;

-- Verificar que se creó
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id,
    LEFT(u.password, 20) as password_preview
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'prueba';
"@

# Guardar SQL en archivo temporal
$tempSqlFile = [System.IO.Path]::GetTempFileName() + ".sql"
$sqlScript | Out-File -FilePath $tempSqlFile -Encoding UTF8

try {
    # Configurar variable de entorno para contraseña MySQL
    $env:MYSQL_PWD = $MySQLPassword
    
    # Ejecutar MySQL
    $result = & mysql -u $MySQLUser $Database -e "source $tempSqlFile" 2>&1
    
    Write-Host $result
    Write-Host ""
    Write-Host "OK: Usuario creado exitosamente" -ForegroundColor Green
    
} catch {
    Write-Host "ERROR al ejecutar MySQL:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    Write-Host "Intenta ejecutar manualmente:" -ForegroundColor Yellow
    Write-Host "  mysql -u $MySQLUser -p $Database" -ForegroundColor Yellow
    Write-Host "  Luego ejecuta el contenido de: $tempSqlFile" -ForegroundColor Yellow
    exit 1
} finally {
    # Limpiar archivo temporal
    if (Test-Path $tempSqlFile) {
        Remove-Item $tempSqlFile -Force
    }
    # Limpiar variable de entorno
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}

# Paso 3: Verificar que el login funciona
Write-Host ""
Write-Host "Paso 3: Verificando que el login funciona..." -ForegroundColor Yellow
try {
    $loginBody = @{
        username = "prueba"
        password = "prueba"
    } | ConvertTo-Json

    $loginHeaders = @{
        "Content-Type" = "application/json"
    }

    $loginResponse = Invoke-WebRequest -Uri "$BaseUrl/api/auth/login" -Method POST -Body $loginBody -Headers $loginHeaders -UseBasicParsing -ErrorAction Stop
    $loginData = $loginResponse.Content | ConvertFrom-Json
    
    Write-Host "OK: Login exitoso!" -ForegroundColor Green
    Write-Host "Mensaje: $($loginData.message)" -ForegroundColor Gray
    if ($loginData.token) {
        Write-Host "Token recibido (longitud: $($loginData.token.Length) caracteres)" -ForegroundColor Gray
    }
    
} catch {
    Write-Host "ERROR: El login fallo" -ForegroundColor Red
    Write-Host "Detalles: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Verifica manualmente:" -ForegroundColor Yellow
    Write-Host "  .\verificar-login.ps1 -Username prueba -Password prueba" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "=== Usuario 'prueba' creado exitosamente ===" -ForegroundColor Green
Write-Host ""
Write-Host "Credenciales:" -ForegroundColor Cyan
Write-Host "  Usuario: prueba" -ForegroundColor Yellow
Write-Host "  Contrasena: prueba" -ForegroundColor Yellow
Write-Host ""
Write-Host "Ahora puedes ejecutar las pruebas de k6:" -ForegroundColor Cyan
Write-Host "  .\ejecutar-k6.ps1 -TestScript `"k6-smoke-test.js`"" -ForegroundColor Yellow
