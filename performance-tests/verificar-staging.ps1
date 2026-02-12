# Script para verificar que staging está configurado correctamente

Write-Host "=========================================="
Write-Host "Verificación de Configuración Staging"
Write-Host "=========================================="
Write-Host ""

$errores = 0

# Verificar base de datos MySQL
Write-Host "1. Verificando base de datos MySQL..." -ForegroundColor Cyan
try {
    $mysqlUser = Read-Host "Usuario MySQL (default: root)"
    if ([string]::IsNullOrWhiteSpace($mysqlUser)) {
        $mysqlUser = "root"
    }
    
    $mysqlPassword = Read-Host "Contraseña MySQL" -AsSecureString
    $mysqlPasswordPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($mysqlPassword)
    )
    
    $env:MYSQL_PWD = $mysqlPasswordPlain
    $result = mysql -u $mysqlUser -e "USE gestion_documental_staging; SHOW TABLES;" 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "   ✅ Base de datos existe" -ForegroundColor Green
        
        # Contar proyectos
        $proyectos = mysql -u $mysqlUser -e "USE gestion_documental_staging; SELECT COUNT(*) as total FROM projects;" 2>&1 | Select-String -Pattern "\d+"
        if ($proyectos) {
            Write-Host "   ✅ Proyectos encontrados: $proyectos" -ForegroundColor Green
        } else {
            Write-Host "   ⚠️  No hay proyectos. Ejecuta: Get-Content performance-tests/generate-test-data.sql | mysql -u $mysqlUser -p gestion_documental_staging" -ForegroundColor Yellow
        }
        
        # Contar usuarios
        $usuarios = mysql -u $mysqlUser -e "USE gestion_documental_staging; SELECT COUNT(*) as total FROM users;" 2>&1 | Select-String -Pattern "\d+"
        if ($usuarios) {
            Write-Host "   ✅ Usuarios encontrados: $usuarios" -ForegroundColor Green
        }
    } else {
        Write-Host "   ❌ Base de datos no existe o no se puede acceder" -ForegroundColor Red
        $errores++
    }
} catch {
    Write-Host "   ❌ Error al verificar MySQL: $_" -ForegroundColor Red
    $errores++
}

Write-Host ""

# Verificar MongoDB
Write-Host "2. Verificando MongoDB..." -ForegroundColor Cyan
try {
    $mongoCheck = mongosh gestion_documental_staging --eval "db.getName()" --quiet 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "   ✅ MongoDB accesible" -ForegroundColor Green
        
        $docs = mongosh gestion_documental_staging --eval "db.audit_logs.countDocuments()" --quiet 2>&1
        if ($docs -and $docs -match "^\d+$") {
            Write-Host "   ✅ Logs de auditoría: $docs" -ForegroundColor Green
        }
    } else {
        Write-Host "   ⚠️  MongoDB no accesible o base de datos vacía" -ForegroundColor Yellow
    }
} catch {
    Write-Host "   ⚠️  MongoDB no disponible (opcional)" -ForegroundColor Yellow
}

Write-Host ""

# Verificar aplicación.properties
Write-Host "3. Verificando configuración..." -ForegroundColor Cyan
if (Test-Path "src/main/resources/application-staging.properties") {
    Write-Host "   ✅ application-staging.properties existe" -ForegroundColor Green
    
    $content = Get-Content "src/main/resources/application-staging.properties" -Raw
    if ($content -match "TU_USUARIO_STAGING" -or $content -match "TU_CONTRASEÑA_STAGING") {
        Write-Host "   ⚠️  Credenciales no configuradas en application-staging.properties" -ForegroundColor Yellow
        $errores++
    } else {
        Write-Host "   ✅ Credenciales configuradas" -ForegroundColor Green
    }
} else {
    Write-Host "   ❌ application-staging.properties no existe" -ForegroundColor Red
    $errores++
}

Write-Host ""

# Verificar k6
Write-Host "4. Verificando k6..." -ForegroundColor Cyan
try {
    $k6Version = k6 version 2>&1
    Write-Host "   ✅ k6 instalado: $k6Version" -ForegroundColor Green
} catch {
    Write-Host "   ❌ k6 no está instalado" -ForegroundColor Red
    $errores++
}

Write-Host ""

# Resumen
Write-Host "=========================================="
if ($errores -eq 0) {
    Write-Host "✅ Todo está configurado correctamente!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Puedes iniciar la aplicación con:"
    Write-Host "   mvn spring-boot:run -Dspring-boot.run.profiles=staging" -ForegroundColor Yellow
} else {
    Write-Host "⚠️  Se encontraron $errores problema(s). Revisa los mensajes arriba." -ForegroundColor Yellow
}
Write-Host "=========================================="
