# Guía Completa: Configurar Staging Realista

Esta guía te ayudará a configurar un entorno de staging completo y realista para las pruebas de rendimiento.

## 🎯 Objetivo

Crear un entorno de staging con:
- ✅ Base de datos MySQL separada con **100,000 proyectos**
- ✅ MongoDB con datos realistas
- ✅ Configuración optimizada para pruebas de rendimiento
- ✅ Métricas y monitoreo habilitados

## 📋 Pasos de Configuración

### Paso 1: Crear Base de Datos y Datos Completo (RECOMENDADO - Todo en uno)

**Opción A: Script completo automático (DDL + DML)**
```powershell
cd performance-tests
.\ejecutar-staging-completo.ps1
```

Este script crea TODO:
- ✅ Base de datos
- ✅ Todas las tablas (DDL)
- ✅ Todos los datos de prueba (DML)

**Opción B: Script SQL completo manual**
```powershell
Get-Content performance-tests/staging-completo-ddl-dml.sql | mysql -u sge -p
```

### Paso 2: Configurar Credenciales

El archivo `application-staging.properties` ya está configurado con tus credenciales:
- Usuario: `sge`
- Password: `Sge12345!`
- Base de datos: `gestion_documental_staging`

Si necesitas cambiarlas, edita `src/main/resources/application-staging.properties`

### Paso 3: (Opcional) Scripts Separados

Si prefieres hacerlo paso a paso:

**Crear solo estructura (DDL):**
```powershell
.\crear-bd-staging.ps1
```

**Generar solo datos (DML):**
```powershell
.\generar-datos-staging.ps1
```

**Tiempo estimado:** 5-15 minutos dependiendo de tu hardware

### Paso 4: Configurar MongoDB Staging

```powershell
# Si tienes mongosh (versión nueva)
mongosh gestion_documental_staging performance-tests/setup-mongodb-test-data.js

# O si tienes mongo (versión legacy)
mongo gestion_documental_staging performance-tests/setup-mongodb-test-data.js
```

**Esto creará:**
- 10,000 logs de auditoría
- Metadatos de documentos asociados a proyectos

### Paso 5: Habilitar Slow Query Log en MySQL (Opcional pero recomendado)

Esto ayudará a identificar consultas lentas durante las pruebas:

```sql
-- Conectarte a MySQL
mysql -u root -p

-- Habilitar slow query log
SET GLOBAL slow_query_log = 'ON';
SET GLOBAL long_query_time = 0.5;  -- Registrar queries > 0.5 segundos
```

### Paso 6: Habilitar MongoDB Profiler (Opcional)

```javascript
// Conectarte a MongoDB
mongosh gestion_documental_staging

// Habilitar profiler
db.setProfilingLevel(1, { slowms: 100 })
```

## ✅ Verificar Configuración

Ejecuta el script de verificación:

```powershell
.\performance-tests\verificar-staging.ps1
```

Este script verificará:
- ✅ Base de datos MySQL existe y tiene datos
- ✅ MongoDB está accesible
- ✅ Credenciales configuradas
- ✅ k6 instalado

## 🚀 Iniciar Aplicación en Modo Staging

```powershell
# Opción 1: Con parámetro Maven
mvn spring-boot:run -Dspring-boot.run.profiles=staging

# Opción 2: Con variable de entorno
$env:SPRING_PROFILES_ACTIVE='staging'
mvn spring-boot:run
```

## 🔍 Verificar que Funciona

### 1. Health Check
```powershell
Invoke-WebRequest -Uri http://localhost:8080/health
```

### 2. Métricas de Actuator
```powershell
Invoke-WebRequest -Uri http://localhost:8080/actuator/health
Invoke-WebRequest -Uri http://localhost:8080/actuator/prometheus
```

### 3. Verificar datos en MySQL
```sql
-- Conectarte a MySQL
mysql -u sge -p gestion_documental_staging

-- Contar proyectos
SELECT COUNT(*) FROM projects;
-- Debería mostrar ~100,000

-- Contar usuarios
SELECT COUNT(*) FROM users;
-- Debería mostrar ~100
```

## 📊 Datos Generados

### MySQL (gestion_documental_staging)

| Tabla | Cantidad | Descripción |
|-------|----------|-------------|
| `users` | ~100 | Usuarios de prueba con diferentes roles |
| `projects` | 100,000 | Proyectos con datos variados |
| `project_keywords` | ~400,000 | Keywords asociadas a proyectos |
| `roles` | 4 | ADMIN, ESCRITURA, LECTURA, AUDITOR |

### MongoDB (gestion_documental_staging)

| Colección | Cantidad | Descripción |
|-----------|----------|-------------|
| `audit_logs` | 10,000 | Logs de auditoría de ejemplo |
| `document_metadata` | ~200,000 | Metadatos de documentos |

## 🎯 Ejecutar Primera Prueba

Una vez que todo esté configurado:

```powershell
# Terminal 1: Aplicación corriendo
mvn spring-boot:run -Dspring-boot.run.profiles=staging

# Terminal 2: Ejecutar smoke test (5-10 minutos)
cd performance-tests
k6 run k6-smoke-test.js
```

## 🔧 Solución de Problemas

### Error: Base de datos no existe
```sql
CREATE DATABASE gestion_documental_staging;
```

### Error: No se pueden crear tablas
La aplicación creará las tablas automáticamente. Asegúrate de que:
- Las migraciones Flyway/Liquibase estén configuradas
- O que `spring.jpa.hibernate.ddl-auto=update` esté en staging (temporalmente)

### Error: Usuario no tiene permisos
```sql
GRANT ALL PRIVILEGES ON gestion_documental_staging.* TO 'sge'@'localhost';
FLUSH PRIVILEGES;
```

### Los datos no se generan
- Verifica que MySQL está corriendo
- Verifica credenciales en el comando
- Revisa logs de MySQL para errores

### MongoDB no responde
- Verifica que MongoDB está corriendo: `mongosh --eval "db.adminCommand('ping')"`
- Verifica que el puerto 27017 está abierto

## 📝 Notas Importantes

1. **Tiempo de generación**: Generar 100k proyectos puede tardar 5-15 minutos
2. **Espacio en disco**: Asegúrate de tener suficiente espacio (~500MB-1GB)
3. **Memoria**: MySQL puede necesitar más memoria con muchos datos
4. **Backup**: Considera hacer backup antes de generar datos masivos

## 🎉 Siguiente Paso

Una vez configurado staging, puedes ejecutar todas las pruebas:

```powershell
cd performance-tests
.\run-all-tests.ps1
```

¡Todo listo para pruebas de rendimiento realistas!
