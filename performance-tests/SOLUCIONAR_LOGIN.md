# Solución: Error "No se pudo obtener token de autenticación"

Este documento te ayuda a diagnosticar y solucionar el error de autenticación en las pruebas de k6.

## 🔍 Diagnóstico Paso a Paso

### Paso 1: Verificar que la aplicación está corriendo

```powershell
# Verificar que la aplicación responde
Invoke-WebRequest -Uri "http://localhost:8080/health" -Method GET
```

**Si falla:**
- La aplicación no está corriendo
- Ejecuta: `.\iniciar-staging.ps1` desde la carpeta `performance-tests`

### Paso 2: Verificar el usuario en la base de datos

```powershell
# Conectar a MySQL
mysql -u sge -p gestion_documental_staging
```

Luego ejecuta:

```sql
-- Verificar que el usuario existe
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'integrationuser';
```

**Si el usuario NO existe:**
```powershell
# Ejecutar el script completo de staging
.\ejecutar-staging-completo.ps1
```

### Paso 3: Verificar la contraseña

El hash de contraseña correcto para `password` es:
```
$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy
```

Verificar en MySQL:
```sql
SELECT 
    username,
    password,
    CASE 
        WHEN password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy' 
        THEN 'Password correcto' 
        ELSE 'Password incorrecto' 
    END as password_status
FROM users 
WHERE username = 'integrationuser';
```

**Si la contraseña es incorrecta**, puedes actualizarla:

```sql
-- Actualizar contraseña a "password"
UPDATE users 
SET password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy'
WHERE username = 'integrationuser';
```

### Paso 4: Probar el login manualmente

Usa el script de verificación:

```powershell
.\verificar-login.ps1
```

O prueba manualmente con PowerShell:

```powershell
$body = @{
    username = "integrationuser"
    password = "password"
} | ConvertTo-Json

$headers = @{
    "Content-Type" = "application/json"
}

$response = Invoke-WebRequest -Uri "http://localhost:8080/api/auth/login" -Method POST -Body $body -Headers $headers
$response.Content
```

**Respuesta esperada:**
```json
{
  "message": "Usuario correcto",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

### Paso 5: Verificar la configuración de Spring Boot

Asegúrate de que la aplicación esté usando el perfil `staging`:

```powershell
# Verificar que el proceso está corriendo con el perfil correcto
Get-Process | Where-Object {$_.ProcessName -like "*java*"}
```

O revisa los logs de la aplicación para ver:
```
The following profiles are active: staging
```

## 🛠️ Soluciones Comunes

### Problema 1: Usuario no existe

**Solución:**
```powershell
# Ejecutar el script completo de staging
cd performance-tests
.\ejecutar-staging-completo.ps1
```

### Problema 2: Contraseña incorrecta

**Solución:**
```sql
-- Conectar a MySQL
mysql -u sge -p gestion_documental_staging

-- Actualizar contraseña
UPDATE users 
SET password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy'
WHERE username = 'integrationuser';
```

### Problema 3: Base de datos incorrecta

Verifica que estás usando la base de datos correcta:

```sql
-- Verificar base de datos actual
SELECT DATABASE();

-- Debe mostrar: gestion_documental_staging
```

Si no, cambia a la base correcta:
```sql
USE gestion_documental_staging;
```

### Problema 4: Aplicación no está corriendo con staging

**Solución:**
```powershell
# Detener cualquier instancia anterior
# Luego iniciar con staging
cd performance-tests
.\iniciar-staging.ps1
```

### Problema 5: Puerto incorrecto

Verifica que la aplicación esté en el puerto 8080:

```powershell
# Verificar qué está escuchando en el puerto 8080
netstat -ano | findstr :8080
```

O cambia la URL en los scripts de k6:
```powershell
.\ejecutar-k6.ps1 -TestScript "k6-smoke-test.js" -BaseUrl "http://localhost:PUERTO"
```

## 📋 Checklist de Verificación

Antes de ejecutar las pruebas, verifica:

- [ ] La aplicación Spring Boot está corriendo
- [ ] La aplicación está usando el perfil `staging`
- [ ] La base de datos `gestion_documental_staging` existe
- [ ] El usuario `integrationuser` existe en la base de datos
- [ ] La contraseña del usuario es `password` (hash correcto)
- [ ] El usuario tiene un rol asignado (role_id no es NULL)
- [ ] El endpoint `/api/auth/login` responde correctamente
- [ ] El endpoint `/health` responde con status 200

## 🔧 Scripts de Ayuda

### Verificar usuario en MySQL

```powershell
# Usar el script SQL incluido
mysql -u sge -p gestion_documental_staging < verificar-usuario.sql
```

### Verificar login

```powershell
.\verificar-login.ps1
```

### Verificar staging completo

```powershell
.\verificar-staging.ps1
```

## 📝 Logs Útiles

Revisa los logs de la aplicación Spring Boot para ver errores específicos:

```powershell
# Los logs deberían estar en:
# logs/staging-audit.txt
# O en la consola donde ejecutaste iniciar-staging.ps1
```

Busca errores como:
- `BadCredentialsException`: Usuario o contraseña incorrectos
- `UserNotFoundException`: Usuario no existe
- Errores de conexión a base de datos

## 🚀 Una vez solucionado

Después de verificar que todo está correcto:

```powershell
# Ejecutar smoke test
.\ejecutar-k6.ps1 -TestScript "k6-smoke-test.js"
```

El smoke test ahora mostrará información de debug mejorada si hay problemas.

## 💡 Notas

- El usuario `integrationuser` debe tener el hash de contraseña correcto
- La aplicación debe estar corriendo con el perfil `staging`
- La base de datos debe ser `gestion_documental_staging` (no la de producción)
- El puerto por defecto es 8080, pero puede cambiar según tu configuración

---

**Si después de seguir estos pasos el problema persiste**, comparte:
1. El resultado de `.\verificar-login.ps1`
2. El resultado de la consulta SQL del usuario
3. Los logs de la aplicación Spring Boot
4. El mensaje de error completo de k6
