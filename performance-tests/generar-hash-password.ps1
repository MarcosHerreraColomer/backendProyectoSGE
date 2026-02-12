# Script para generar el hash BCrypt de una contraseña usando Spring Boot
# Uso: .\generar-hash-password.ps1 -Password "prueba"

param(
    [string]$Password = "prueba",
    [string]$BaseUrl = "http://localhost:8080"
)

Write-Host "=== Generar Hash BCrypt para contraseña ===" -ForegroundColor Cyan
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
Write-Host "Para generar el hash BCrypt correcto, necesitas:" -ForegroundColor Yellow
Write-Host ""
Write-Host "OPCION 1 - Usar un generador online:" -ForegroundColor Cyan
Write-Host "  1. Ve a: https://bcrypt-generator.com/" -ForegroundColor Yellow
Write-Host "  2. Ingresa la contrasena: $Password" -ForegroundColor Yellow
Write-Host "  3. Rounds: 10" -ForegroundColor Yellow
Write-Host "  4. Copia el hash generado" -ForegroundColor Yellow
Write-Host ""
Write-Host "OPCION 2 - Usar Java directamente:" -ForegroundColor Cyan
Write-Host "  Crea un archivo temporal con este codigo Java:" -ForegroundColor Yellow
Write-Host ""
Write-Host "  import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;" -ForegroundColor Gray
Write-Host "  BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();" -ForegroundColor Gray
Write-Host "  String hash = encoder.encode(`"$Password`");" -ForegroundColor Gray
Write-Host "  System.out.println(hash);" -ForegroundColor Gray
Write-Host ""
Write-Host "OPCION 3 - Usar el script SQL con hash conocido:" -ForegroundColor Cyan
Write-Host "  El hash para 'prueba' con rounds 10 es aproximadamente:" -ForegroundColor Yellow
Write-Host "  (necesitas generarlo con una de las opciones anteriores)" -ForegroundColor Yellow
Write-Host ""
Write-Host "Una vez tengas el hash, actualiza el usuario en MySQL:" -ForegroundColor Cyan
Write-Host "  UPDATE users SET password = '[HASH_GENERADO]' WHERE username = 'prueba';" -ForegroundColor Yellow
