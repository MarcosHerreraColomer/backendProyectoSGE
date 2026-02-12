# Script para verificar que el login funciona correctamente
# Uso: .\verificar-login.ps1

param(
    [string]$BaseUrl = "http://localhost:8080",
    [string]$Username = "integrationuser",
    [string]$Password = "password"
)

Write-Host "=== Verificacion de Login ===" -ForegroundColor Cyan
Write-Host "URL: $BaseUrl" -ForegroundColor Yellow
Write-Host "Usuario: $Username" -ForegroundColor Yellow
Write-Host ""

# Verificar que la aplicacion esta corriendo
Write-Host "1. Verificando que la aplicacion esta corriendo..." -ForegroundColor Cyan
try {
    $healthResponse = Invoke-WebRequest -Uri "$BaseUrl/health" -Method GET -UseBasicParsing -ErrorAction Stop
    if ($healthResponse.StatusCode -eq 200) {
        Write-Host "   OK: Aplicacion esta corriendo" -ForegroundColor Green
        Write-Host "   Respuesta: $($healthResponse.Content)" -ForegroundColor Gray
    }
} catch {
    Write-Host "   ERROR: La aplicacion no esta corriendo o no responde" -ForegroundColor Red
    Write-Host "   Detalles: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "   Asegurate de que la aplicacion Spring Boot este corriendo con:" -ForegroundColor Yellow
    Write-Host "   .\iniciar-staging.ps1" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Intentar login
Write-Host "2. Intentando login..." -ForegroundColor Cyan
try {
    $body = @{
        username = $Username
        password = $Password
    } | ConvertTo-Json

    $headers = @{
        "Content-Type" = "application/json"
    }

    $loginResponse = Invoke-WebRequest -Uri "$BaseUrl/api/auth/login" -Method POST -Body $body -Headers $headers -UseBasicParsing -ErrorAction Stop
    
    Write-Host "   OK: Login exitoso" -ForegroundColor Green
    Write-Host "   Status Code: $($loginResponse.StatusCode)" -ForegroundColor Gray
    
    $responseContent = $loginResponse.Content | ConvertFrom-Json
    Write-Host "   Mensaje: $($responseContent.message)" -ForegroundColor Gray
    
    if ($responseContent.token) {
        $tokenLength = $responseContent.token.Length
        Write-Host "   OK: Token recibido (longitud: $tokenLength caracteres)" -ForegroundColor Green
        Write-Host ""
        $tokenPreview = $responseContent.token.Substring(0, [Math]::Min(50, $tokenLength))
        Write-Host "   Token (primeros 50 caracteres): $tokenPreview..." -ForegroundColor Gray
    } else {
        Write-Host "   ERROR: No se recibio token en la respuesta" -ForegroundColor Red
        Write-Host "   Respuesta completa: $($loginResponse.Content)" -ForegroundColor Yellow
        exit 1
    }
    
} catch {
    Write-Host "   ERROR: Login fallo" -ForegroundColor Red
    Write-Host "   Detalles: $($_.Exception.Message)" -ForegroundColor Red
    
    if ($_.Exception.Response) {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "   Status Code: $statusCode" -ForegroundColor Yellow
        
        try {
            $errorStream = $_.Exception.Response.GetResponseStream()
            $reader = New-Object System.IO.StreamReader($errorStream)
            $errorBody = $reader.ReadToEnd()
            Write-Host "   Respuesta de error: $errorBody" -ForegroundColor Yellow
            
            $errorJson = $errorBody | ConvertFrom-Json
            if ($errorJson.message) {
                Write-Host "   Mensaje: $($errorJson.message)" -ForegroundColor Yellow
            }
        } catch {
            Write-Host "   No se pudo leer el cuerpo de la respuesta de error" -ForegroundColor Yellow
        }
    }
    
    Write-Host ""
    Write-Host "   Posibles causas:" -ForegroundColor Yellow
    Write-Host "   1. El usuario '$Username' no existe en la base de datos de staging" -ForegroundColor Yellow
    Write-Host "   2. La contrasena es incorrecta" -ForegroundColor Yellow
    Write-Host "   3. El usuario existe pero no tiene el rol correcto" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "   Para verificar el usuario en MySQL:" -ForegroundColor Cyan
    Write-Host "   mysql -u sge -p gestion_documental_staging" -ForegroundColor Cyan
    Write-Host "   SELECT id, username, email, role_id FROM users WHERE username = '$Username';" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "   Para crear/verificar el usuario, ejecuta:" -ForegroundColor Cyan
    Write-Host "   .\ejecutar-staging-completo.ps1" -ForegroundColor Cyan
    
    exit 1
}

Write-Host ""
Write-Host "=== Verificacion completada exitosamente ===" -ForegroundColor Green
Write-Host ""
Write-Host "Ahora puedes ejecutar las pruebas de k6:" -ForegroundColor Cyan
Write-Host '  .\ejecutar-k6.ps1 -TestScript "k6-smoke-test.js"' -ForegroundColor Yellow
