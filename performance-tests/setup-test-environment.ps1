# Script PowerShell para configurar el entorno de pruebas de rendimiento

Write-Host "=========================================="
Write-Host "Configuración del Entorno de Pruebas"
Write-Host "=========================================="
Write-Host ""

# Verificar que k6 está instalado
try {
    $k6Version = k6 version 2>&1
    Write-Host "✅ k6 está instalado: $k6Version"
} catch {
    Write-Host "❌ k6 no está instalado"
    Write-Host "Instala k6 desde: https://k6.io/docs/getting-started/installation/"
    exit 1
}

# Verificar que MySQL está disponible
try {
    $mysqlVersion = mysql --version 2>&1
    Write-Host "✅ mysql client está disponible"
} catch {
    Write-Host "⚠️  mysql client no está instalado (opcional para scripts SQL)"
}

# Verificar que MongoDB está disponible
try {
    $mongoVersion = mongosh --version 2>&1
    Write-Host "✅ mongosh está disponible"
} catch {
    try {
        $mongoVersion = mongo --version 2>&1
        Write-Host "✅ mongo client está disponible"
    } catch {
        Write-Host "⚠️  mongo/mongosh client no está instalado (opcional para scripts JS)"
    }
}

Write-Host ""
Write-Host "=========================================="
Write-Host "Pasos para configurar el entorno:"
Write-Host "=========================================="
Write-Host ""
Write-Host "1. Crear base de datos de staging en MySQL:"
Write-Host "   CREATE DATABASE gestion_documental_staging;"
Write-Host ""
Write-Host "2. Generar datos de prueba en MySQL:"
Write-Host "   mysql -u usuario -p gestion_documental_staging < generate-test-data.sql"
Write-Host ""
Write-Host "3. Generar datos de prueba en MongoDB:"
Write-Host "   mongosh gestion_documental_staging setup-mongodb-test-data.js"
Write-Host ""
Write-Host "4. Configurar aplicación Spring Boot con perfil staging:"
Write-Host "   mvn spring-boot:run -Dspring-boot.run.profiles=staging"
Write-Host "   O establecer variable: `$env:SPRING_PROFILES_ACTIVE='staging'"
Write-Host ""
Write-Host "5. Verificar que la aplicación está corriendo:"
Write-Host "   Invoke-WebRequest -Uri http://localhost:8080/health"
Write-Host "   Invoke-WebRequest -Uri http://localhost:8080/actuator/health"
Write-Host ""
Write-Host "6. Verificar métricas de Prometheus:"
Write-Host "   (Invoke-WebRequest -Uri http://localhost:8080/actuator/prometheus).Content | Select-String 'http_server_requests'"
Write-Host ""
Write-Host "7. Ejecutar pruebas:"
Write-Host "   .\run-all-tests.ps1"
Write-Host ""
Write-Host "=========================================="
