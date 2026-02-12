# Script PowerShell para configurar staging completo de forma realista
# Este script guía paso a paso la configuración de staging

Write-Host "=========================================="
Write-Host "Configuración de Staging - Paso a Paso"
Write-Host "=========================================="
Write-Host ""

# Paso 1: Crear base de datos MySQL de staging
Write-Host "PASO 1: Crear base de datos MySQL de staging" -ForegroundColor Cyan
Write-Host "Ejecutando script SQL para crear la BD..."
Write-Host ""

$mysqlUser = Read-Host "Usuario MySQL (default: root)"
if ([string]::IsNullOrWhiteSpace($mysqlUser)) {
    $mysqlUser = "root"
}

$mysqlPassword = Read-Host "Contraseña MySQL" -AsSecureString
$mysqlPasswordPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($mysqlPassword)
)

try {
    $env:MYSQL_PWD = $mysqlPasswordPlain
    Get-Content "performance-tests/setup-staging-database.sql" | mysql -u $mysqlUser
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Base de datos creada exitosamente" -ForegroundColor Green
    } else {
        throw "Error al ejecutar script SQL"
    }
} catch {
    Write-Host "⚠️  Error al crear base de datos. Ejecuta manualmente:" -ForegroundColor Yellow
    Write-Host "   Get-Content performance-tests/setup-staging-database.sql | mysql -u $mysqlUser -p" -ForegroundColor Yellow
}

Write-Host ""

# Paso 2: Ejecutar migraciones (si usas Flyway/Liquibase)
Write-Host "PASO 2: Verificar estructura de tablas" -ForegroundColor Cyan
Write-Host "La aplicación creará las tablas automáticamente al iniciar con perfil staging"
Write-Host ""

# Paso 3: Generar datos de prueba
Write-Host "PASO 3: Generar datos de prueba realistas" -ForegroundColor Cyan
Write-Host "Esto creará:" -ForegroundColor Yellow
Write-Host "  - 100 usuarios de prueba"
Write-Host "  - 100,000 proyectos"
Write-Host "  - ~400,000 keywords"
Write-Host ""
$generarDatos = Read-Host "¿Generar datos de prueba ahora? (s/n)"
if ($generarDatos -eq "s" -or $generarDatos -eq "S") {
    Write-Host "Generando datos... Esto puede tardar varios minutos..." -ForegroundColor Yellow
    
    try {
        $env:MYSQL_PWD = $mysqlPasswordPlain
        Write-Host "   Esto puede tardar varios minutos..." -ForegroundColor Yellow
        Get-Content "performance-tests/generate-test-data.sql" | mysql -u $mysqlUser gestion_documental_staging
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Datos generados exitosamente" -ForegroundColor Green
        } else {
            throw "Error al ejecutar script SQL"
        }
    } catch {
        Write-Host "⚠️  Error al generar datos. Ejecuta manualmente:" -ForegroundColor Yellow
        Write-Host "   Get-Content performance-tests/generate-test-data.sql | mysql -u $mysqlUser -p gestion_documental_staging" -ForegroundColor Yellow
    }
} else {
    Write-Host "Omitido. Puedes generarlos después con:" -ForegroundColor Yellow
    Write-Host "   Get-Content performance-tests/generate-test-data.sql | mysql -u $mysqlUser -p gestion_documental_staging" -ForegroundColor Yellow
}

Write-Host ""

# Paso 4: Configurar MongoDB
Write-Host "PASO 4: Configurar MongoDB" -ForegroundColor Cyan
Write-Host "¿Tienes MongoDB corriendo? (s/n)"
$mongoRunning = Read-Host
if ($mongoRunning -eq "s" -or $mongoRunning -eq "S") {
    Write-Host "Generando datos de prueba en MongoDB..." -ForegroundColor Yellow
    
    # Verificar si mongosh está disponible
    try {
        $mongoshVersion = mongosh --version 2>&1
        Write-Host "Usando mongosh..." -ForegroundColor Green
        mongosh gestion_documental_staging performance-tests/setup-mongodb-test-data.js
        Write-Host "✅ Datos de MongoDB generados" -ForegroundColor Green
    } catch {
        try {
            $mongoVersion = mongo --version 2>&1
            Write-Host "Usando mongo (legacy)..." -ForegroundColor Green
            mongo gestion_documental_staging performance-tests/setup-mongodb-test-data.js
            Write-Host "✅ Datos de MongoDB generados" -ForegroundColor Green
        } catch {
            Write-Host "⚠️  MongoDB client no encontrado. Ejecuta manualmente:" -ForegroundColor Yellow
            Write-Host "   mongosh gestion_documental_staging performance-tests/setup-mongodb-test-data.js" -ForegroundColor Yellow
        }
    }
} else {
    Write-Host "⚠️  Asegúrate de tener MongoDB corriendo antes de ejecutar las pruebas" -ForegroundColor Yellow
}

Write-Host ""

# Paso 5: Habilitar slow query log en MySQL
Write-Host "PASO 5: Configurar MySQL Slow Query Log (opcional pero recomendado)" -ForegroundColor Cyan
Write-Host "Para identificar consultas lentas durante las pruebas"
Write-Host ""
$configSlowLog = Read-Host "¿Configurar slow query log ahora? (s/n)"
if ($configSlowLog -eq "s" -or $configSlowLog -eq "S") {
    Write-Host "Ejecutando configuración..." -ForegroundColor Yellow
    try {
        $env:MYSQL_PWD = $mysqlPasswordPlain
        mysql -u $mysqlUser -e "SET GLOBAL slow_query_log = 'ON'; SET GLOBAL long_query_time = 0.5;"
        Write-Host "✅ Slow query log configurado (queries > 0.5s se registrarán)" -ForegroundColor Green
    } catch {
        Write-Host "⚠️  Error. Ejecuta manualmente en MySQL:" -ForegroundColor Yellow
        Write-Host "   SET GLOBAL slow_query_log = 'ON';" -ForegroundColor Yellow
        Write-Host "   SET GLOBAL long_query_time = 0.5;" -ForegroundColor Yellow
    }
}

Write-Host ""

# Resumen final
Write-Host "=========================================="
Write-Host "Resumen de Configuración" -ForegroundColor Green
Write-Host "=========================================="
Write-Host ""
Write-Host "✅ Base de datos: gestion_documental_staging"
Write-Host "✅ Configuración: application-staging.properties"
Write-Host ""
Write-Host "Próximos pasos:" -ForegroundColor Cyan
Write-Host "1. Iniciar aplicación con perfil staging:"
Write-Host "   mvn spring-boot:run -Dspring-boot.run.profiles=staging" -ForegroundColor Yellow
Write-Host ""
Write-Host "2. Verificar que está corriendo:"
Write-Host "   Invoke-WebRequest -Uri http://localhost:8080/health" -ForegroundColor Yellow
Write-Host ""
Write-Host "3. Ejecutar primera prueba:"
Write-Host "   cd performance-tests" -ForegroundColor Yellow
Write-Host "   k6 run k6-smoke-test.js" -ForegroundColor Yellow
Write-Host ""
Write-Host "=========================================="
