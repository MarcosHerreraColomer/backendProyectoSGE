# Script simplificado que genera el hash y muestra el SQL para ejecutar manualmente
# Uso: .\actualizar-hash-manual.ps1 -Username "integrationuser" -Password "password"

param(
    [string]$Username = "integrationuser",
    [string]$Password = "password",
    [string]$BaseUrl = "http://localhost:8080"
)

Write-Host "=== Generar Hash y SQL para Actualizar Manualmente ===" -ForegroundColor Cyan
Write-Host "Usuario: $Username" -ForegroundColor Yellow
Write-Host "Contrasena: $Password" -ForegroundColor Yellow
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

# Generar hash BCrypt usando el endpoint de Spring Boot
Write-Host "Generando hash BCrypt correcto..." -ForegroundColor Yellow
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
    Write-Host ""
    
    # Escapar comillas simples para SQL
    $escapedHash = $passwordHash -replace "'", "''"
    
    # Mostrar el SQL para ejecutar manualmente
    Write-Host "=== SQL PARA EJECUTAR MANUALMENTE ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Ejecuta este comando en MySQL:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "mysql -u sge -p gestion_documental_staging" -ForegroundColor White
    Write-Host ""
    Write-Host "Luego ejecuta este SQL:" -ForegroundColor Yellow
    Write-Host ""
    
    $sql = "USE gestion_documental_staging;`r`nUPDATE users SET password = '$escapedHash' WHERE username = '$Username';`r`nSELECT id, username, email, LEFT(password, 20) as password_preview FROM users WHERE username = '$Username';"
    
    Write-Host $sql -ForegroundColor Green
    Write-Host ""
    
    # Guardar en archivo SQL
    $sqlFile = "actualizar-hash-$Username.sql"
    $sql | Out-File -FilePath $sqlFile -Encoding UTF8
    Write-Host "SQL guardado en: $sqlFile" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Para ejecutarlo automaticamente:" -ForegroundColor Yellow
    Write-Host "  mysql -u sge -p gestion_documental_staging < $sqlFile" -ForegroundColor White
    Write-Host ""
    
    Write-Host "=== Despues de ejecutar el SQL, verifica el login ===" -ForegroundColor Cyan
    Write-Host "  .\verificar-login.ps1 -Username $Username -Password $Password" -ForegroundColor Yellow
    
} catch {
    Write-Host "ERROR: No se pudo generar el hash" -ForegroundColor Red
    Write-Host "Detalles: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
