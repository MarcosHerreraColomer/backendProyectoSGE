# Script para actualizar el hash de contraseña de un usuario existente
# Usa Spring Boot para generar el hash correcto y luego actualiza la BD
# Uso: .\actualizar-hash-usuario.ps1 -Username "integrationuser" -Password "password"

param(
    [string]$Username = "integrationuser",
    [string]$Password = "password",
    [string]$MySQLUser = "sge",
    [string]$MySQLPassword = "",
    [string]$Database = "gestion_documental_staging",
    [string]$BaseUrl = "http://localhost:8080",
    [string]$MySQLPath = ""
)

Write-Host "=== Actualizar Hash de Contrasena para Usuario Existente ===" -ForegroundColor Cyan
Write-Host "Usuario: $Username" -ForegroundColor Yellow
Write-Host "Contrasena: $Password" -ForegroundColor Yellow
Write-Host ""

# Buscar MySQL
Write-Host "Buscando MySQL..." -ForegroundColor Cyan
$mysqlExe = $null

# Si se proporciona la ruta manualmente
if ($MySQLPath -and (Test-Path $MySQLPath)) {
    $mysqlExe = $MySQLPath
    Write-Host "Usando ruta proporcionada: $mysqlExe" -ForegroundColor Green
} else {
    # Buscar en PATH primero
    $mysqlInPath = Get-Command mysql -ErrorAction SilentlyContinue
    if ($mysqlInPath) {
        $mysqlExe = $mysqlInPath.Source
        Write-Host "Encontrado en PATH: $mysqlExe" -ForegroundColor Green
    } else {
        # Buscar en ubicaciones comunes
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
        
        foreach ($path in $mysqlPaths) {
            if (Test-Path $path) {
                $mysqlExe = $path
                Write-Host "Encontrado: $mysqlExe" -ForegroundColor Green
                break
            }
        }
    }
}

if (-not $mysqlExe) {
    Write-Host "ERROR: MySQL no encontrado" -ForegroundColor Red
    Write-Host ""
    Write-Host "Por favor, proporciona la ruta completa de mysql.exe:" -ForegroundColor Yellow
    Write-Host "  .\actualizar-hash-usuario.ps1 -MySQLPath `"C:\ruta\a\mysql.exe`"" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "O agrega MySQL al PATH de Windows" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Verificar que la aplicación está corriendo
Write-Host "Verificando que la aplicacion esta corriendo..." -ForegroundColor Cyan
try {
    $healthResponse = Invoke-WebRequest -Uri "$BaseUrl/health" -Method GET -UseBasicParsing -ErrorAction Stop
    if ($healthResponse.StatusCode -eq 200) {
        Write-Host "OK: Aplicacion esta corriendo" -ForegroundColor Green
    }
} catch {
    Write-Host "ERROR: La aplicacion no esta corriendo" -ForegroundColor Red
    Write-Host "Inicia la aplicacion primero con: .\iniciar-staging.ps1" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Paso 1: Generar hash BCrypt usando el endpoint de Spring Boot
Write-Host "Paso 1: Generando hash BCrypt correcto..." -ForegroundColor Yellow
try {
    $body = @{
        password = $Password
    } | ConvertTo-Json

    $headers = @{
        "Content-Type" = "application/json"
    }

    $hashResponse = Invoke-WebRequest -Uri "$BaseUrl/api/auth/hash-password" -Method POST -Body $body -Headers $headers -UseBasicParsing -ErrorAction Stop
    $hashData = $hashResponse.Content | ConvertFrom-Json
    $passwordHash = $hashData.hash
    
    Write-Host "OK: Hash generado exitosamente" -ForegroundColor Green
    Write-Host "Hash (primeros 30 caracteres): $($passwordHash.Substring(0, [Math]::Min(30, $passwordHash.Length)))..." -ForegroundColor Gray
    Write-Host ""
} catch {
    Write-Host "ERROR: No se pudo generar el hash" -ForegroundColor Red
    Write-Host "Detalles: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Asegurate de que:" -ForegroundColor Yellow
    Write-Host "  1. La aplicacion Spring Boot este corriendo" -ForegroundColor Yellow
    Write-Host "  2. El endpoint /api/auth/hash-password este disponible" -ForegroundColor Yellow
    Write-Host "  3. Reinicia la aplicacion si acabas de agregar el endpoint" -ForegroundColor Yellow
    exit 1
}

# Paso 2: Verificar que el usuario existe
Write-Host "Paso 2: Verificando que el usuario existe..." -ForegroundColor Yellow

$checkUserSql = @"
USE $Database;
SELECT id, username, email, role_id FROM users WHERE username = '$Username';
"@

$tempCheckFile = [System.IO.Path]::GetTempFileName() + ".sql"
$checkUserSql | Out-File -FilePath $tempCheckFile -Encoding UTF8

try {
    # Crear archivo de opciones de MySQL para pasar la contraseña de forma segura
    $mysqlConfigFile = [System.IO.Path]::GetTempFileName() + ".cnf"
    $mysqlConfigFile = (Resolve-Path $mysqlConfigFile -ErrorAction SilentlyContinue).Path
    if (-not $mysqlConfigFile) {
        $mysqlConfigFile = [System.IO.Path]::GetFullPath($mysqlConfigFile)
    }
    
    $configContent = "[client]`r`nuser=$MySQLUser`r`npassword=$MySQLPassword`r`n"
    $configContent | Out-File -FilePath $mysqlConfigFile -Encoding ASCII -NoNewline
    
    # Usar Get-Content y pipe para pasar el SQL
    # Usar --defaults-extra-file en lugar de --defaults-file
    $checkResult = Get-Content $tempCheckFile | & "$mysqlExe" --defaults-extra-file="$mysqlConfigFile" "$Database" 2>&1
    
    # Limpiar archivo de configuración inmediatamente
    Remove-Item $mysqlConfigFile -Force -ErrorAction SilentlyContinue
    
    if ($LASTEXITCODE -ne 0 -or $checkResult -match "ERROR" -or $checkResult -match "Access denied") {
        Write-Host "ERROR: No se pudo conectar a MySQL o el usuario no existe" -ForegroundColor Red
        Write-Host $checkResult -ForegroundColor Red
        Remove-Item $tempCheckFile -Force -ErrorAction SilentlyContinue
        exit 1
    }
    
    if ($checkResult -match "0 rows" -or $checkResult -notmatch $Username) {
        Write-Host "ERROR: El usuario '$Username' no existe en la base de datos" -ForegroundColor Red
        Write-Host ""
        Write-Host "Usuarios disponibles:" -ForegroundColor Yellow
        $mysqlConfigFile2 = [System.IO.Path]::GetTempFileName() + ".cnf"
        $configContent2 = "[client]`r`nuser=$MySQLUser`r`npassword=$MySQLPassword`r`n"
        $configContent2 | Out-File -FilePath $mysqlConfigFile2 -Encoding ASCII -NoNewline
        $usersList = & "$mysqlExe" --defaults-extra-file="$mysqlConfigFile2" "$Database" -e "SELECT username FROM users LIMIT 10;" 2>&1
        Remove-Item $mysqlConfigFile2 -Force -ErrorAction SilentlyContinue
        Write-Host $usersList
        Remove-Item $tempCheckFile -Force -ErrorAction SilentlyContinue
        exit 1
    }
    
    Write-Host "OK: Usuario encontrado" -ForegroundColor Green
    Write-Host $checkResult
    
} catch {
    Write-Host "ERROR al verificar usuario:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Remove-Item $tempCheckFile -Force -ErrorAction SilentlyContinue
    if (Test-Path $mysqlConfigFile) { Remove-Item $mysqlConfigFile -Force -ErrorAction SilentlyContinue }
    exit 1
} finally {
    Remove-Item $tempCheckFile -Force -ErrorAction SilentlyContinue
}

Write-Host ""

# Paso 3: Actualizar el hash en la base de datos
Write-Host "Paso 3: Actualizando hash en la base de datos..." -ForegroundColor Yellow

# Escapar comillas simples en el hash para SQL
$escapedHash = $passwordHash -replace "'", "''"

$updateSql = @"
USE $Database;

-- Actualizar el hash de contraseña
UPDATE users 
SET password = '$escapedHash'
WHERE username = '$Username';

-- Verificar que se actualizó
SELECT 
    id,
    username,
    email,
    LEFT(password, 20) as password_preview,
    CASE 
        WHEN password LIKE '`$2a`$10`$%' THEN 'Hash correcto (tiene prefijo `$2a`$)'
        WHEN password LIKE '`$2b`$10`$%' THEN 'Hash correcto (tiene prefijo `$2b`$)'
        ELSE 'Formato desconocido'
    END as formato_hash
FROM users 
WHERE username = '$Username';
"@

$tempSqlFile = [System.IO.Path]::GetTempFileName() + ".sql"
$updateSql | Out-File -FilePath $tempSqlFile -Encoding UTF8

try {
    # Crear archivo de opciones de MySQL para pasar la contraseña de forma segura
    $mysqlConfigFile = [System.IO.Path]::GetTempFileName() + ".cnf"
    $mysqlConfigFile = (Resolve-Path $mysqlConfigFile -ErrorAction SilentlyContinue).Path
    if (-not $mysqlConfigFile) {
        $mysqlConfigFile = [System.IO.Path]::GetFullPath($mysqlConfigFile)
    }
    
    $configContent = "[client]`r`nuser=$MySQLUser`r`npassword=$MySQLPassword`r`n"
    $configContent | Out-File -FilePath $mysqlConfigFile -Encoding ASCII -NoNewline
    
    # Usar Get-Content y pipe para pasar el SQL
    # Usar --defaults-extra-file en lugar de --defaults-file
    $result = Get-Content $tempSqlFile | & "$mysqlExe" --defaults-extra-file="$mysqlConfigFile" "$Database" 2>&1
    
    # Limpiar archivo de configuración inmediatamente
    Remove-Item $mysqlConfigFile -Force -ErrorAction SilentlyContinue
    
    if ($LASTEXITCODE -ne 0 -or $result -match "ERROR" -or $result -match "Access denied") {
        Write-Host "ERROR al actualizar hash:" -ForegroundColor Red
        Write-Host $result -ForegroundColor Red
        Write-Host ""
        Write-Host "Intenta ejecutar manualmente:" -ForegroundColor Yellow
        Write-Host "  `"$mysqlExe`" -u $MySQLUser -p $Database" -ForegroundColor Yellow
        Write-Host "  UPDATE users SET password = '[HASH]' WHERE username = '$Username';" -ForegroundColor Yellow
        Remove-Item $tempSqlFile -Force -ErrorAction SilentlyContinue
        exit 1
    }
    
    Write-Host $result
    Write-Host ""
    Write-Host "OK: Hash actualizado exitosamente" -ForegroundColor Green
    
} catch {
    Write-Host "ERROR al actualizar hash:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    Write-Host "Intenta ejecutar manualmente:" -ForegroundColor Yellow
    Write-Host "  `"$mysqlExe`" -u $MySQLUser -p $Database" -ForegroundColor Yellow
    Write-Host "  UPDATE users SET password = '[HASH]' WHERE username = '$Username';" -ForegroundColor Yellow
    Remove-Item $tempSqlFile -Force -ErrorAction SilentlyContinue
    if (Test-Path $mysqlConfigFile) { Remove-Item $mysqlConfigFile -Force -ErrorAction SilentlyContinue }
    exit 1
} finally {
    Remove-Item $tempSqlFile -Force -ErrorAction SilentlyContinue
    if (Test-Path $mysqlConfigFile) { Remove-Item $mysqlConfigFile -Force -ErrorAction SilentlyContinue }
}

# Paso 4: Verificar que el login funciona
Write-Host ""
Write-Host "Paso 4: Verificando que el login funciona..." -ForegroundColor Yellow
try {
    $loginBody = @{
        username = $Username
        password = $Password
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
    Write-Host "ERROR: El login aun falla" -ForegroundColor Red
    Write-Host "Detalles: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Verifica manualmente:" -ForegroundColor Yellow
    Write-Host "  .\verificar-login.ps1 -Username $Username -Password $Password" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "=== Hash actualizado exitosamente ===" -ForegroundColor Green
Write-Host ""
Write-Host "Credenciales actualizadas:" -ForegroundColor Cyan
Write-Host "  Usuario: $Username" -ForegroundColor Yellow
Write-Host "  Contrasena: $Password" -ForegroundColor Yellow
Write-Host ""
Write-Host "Ahora puedes ejecutar las pruebas de k6:" -ForegroundColor Cyan
Write-Host "  .\ejecutar-k6.ps1 -TestScript `"k6-smoke-test.js`"" -ForegroundColor Yellow
