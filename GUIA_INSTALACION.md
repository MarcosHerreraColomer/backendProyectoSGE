# Guía de Instalación y Configuración - Pruebas de Rendimiento

## ✅ Lo que YA está configurado

1. ✅ **Dependencias Maven**: Actuator y Micrometer ya están en `pom.xml`
2. ✅ **Configuración de métricas**: `application-staging.properties` creado
3. ✅ **Scripts de pruebas k6**: Todos los scripts creados en `performance-tests/`
4. ✅ **Documentación**: Plan completo documentado

## 📦 Lo que NECESITAS instalar/configurar

### 1. Instalar k6 (Herramienta de pruebas de carga)

**Opción A: Con Chocolatey (recomendado en Windows)**
```powershell
# Si tienes Chocolatey instalado:
choco install k6
```

**Opción B: Descarga manual**
1. Ve a: https://k6.io/docs/getting-started/installation/
2. Descarga el instalador para Windows
3. O usa winget:
```powershell
winget install k6
```

**Opción C: Con Scoop**
```powershell
scoop install k6
```

**Verificar instalación:**
```powershell
k6 version
```

### 2. Actualizar dependencias Maven

Ejecuta este comando para descargar las nuevas dependencias (Micrometer):

```powershell
mvn clean install
```

O si solo quieres descargar dependencias sin compilar:

```powershell
mvn dependency:resolve
```

### 3. Configurar entorno de staging (OPCIONAL pero recomendado)

#### 3.1 Crear base de datos de staging en MySQL

```sql
CREATE DATABASE gestion_documental_staging;
```

#### 3.2 Generar datos de prueba (OPCIONAL)

Si quieres probar con datos realistas (100k proyectos):

```powershell
# MySQL
mysql -u tu_usuario -p gestion_documental_staging < performance-tests/generate-test-data.sql

# MongoDB (si tienes mongosh instalado)
mongosh gestion_documental_staging performance-tests/setup-mongodb-test-data.js
```

**Nota**: Puedes ejecutar las pruebas sin estos datos, pero serán más realistas con ellos.

### 4. Configurar aplicación.properties para staging

Edita `src/main/resources/application-staging.properties` con tus credenciales:

```properties
# MySQL - staging
spring.datasource.url=jdbc:mysql://localhost:3306/gestion_documental_staging?...
spring.datasource.username=TU_USUARIO
spring.datasource.password=TU_CONTRASEÑA

# MongoDB - staging
spring.data.mongodb.uri=mongodb://localhost:27017/gestion_documental_staging

# JWT
app.jwt-secret=TU_CLAVE_SECRETA_DE_MAS_DE_32_CARACTERES...
```

### 5. Crear usuario de prueba

Asegúrate de tener un usuario para las pruebas:

```sql
-- En tu base de datos MySQL
INSERT INTO users (username, password, email, role_id)
VALUES ('integrationuser', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'integration@test.com', 3)
ON DUPLICATE KEY UPDATE username = username;
-- Password: "password"
```

O usa el script SQL que ya incluye este usuario: `performance-tests/generate-test-data.sql`

## 🚀 Cómo ejecutar las pruebas

### Paso 1: Iniciar la aplicación

```powershell
# Opción A: Con perfil staging
mvn spring-boot:run -Dspring-boot.run.profiles=staging

# Opción B: Con variable de entorno
$env:SPRING_PROFILES_ACTIVE='staging'
mvn spring-boot:run

# Opción C: Sin staging (usa application.properties normal)
mvn spring-boot:run
```

### Paso 2: Verificar que está corriendo

Abre otra terminal y verifica:

```powershell
# Health check básico
Invoke-WebRequest -Uri http://localhost:8080/health

# Métricas de Actuator
Invoke-WebRequest -Uri http://localhost:8080/actuator/health
Invoke-WebRequest -Uri http://localhost:8080/actuator/prometheus
```

### Paso 3: Ejecutar pruebas

```powershell
cd performance-tests

# Prueba individual (Smoke test - 5-10 min)
k6 run k6-smoke-test.js

# O ejecutar todas las pruebas
.\run-all-tests.ps1
```

## 📋 Checklist rápido

- [ ] Instalar k6 (`k6 version` debe funcionar)
- [ ] Ejecutar `mvn clean install` para descargar dependencias
- [ ] (Opcional) Crear base de datos de staging
- [ ] (Opcional) Generar datos de prueba
- [ ] Configurar `application-staging.properties` con tus credenciales
- [ ] Crear usuario `integrationuser` con password `password`
- [ ] Iniciar aplicación Spring Boot
- [ ] Ejecutar primera prueba: `k6 run performance-tests/k6-smoke-test.js`

## 🔍 Verificar que todo funciona

### 1. Verificar k6 instalado:
```powershell
k6 version
# Debe mostrar algo como: k6 v0.xx.x (xxxx/xxxx, go1.xx.x, windows/amd64)
```

### 2. Verificar dependencias Maven:
```powershell
mvn dependency:tree | Select-String "micrometer-registry-prometheus"
# Debe mostrar la dependencia
```

### 3. Verificar aplicación corriendo:
```powershell
curl http://localhost:8080/health
# O en PowerShell:
(Invoke-WebRequest -Uri http://localhost:8080/health).Content
```

### 4. Verificar métricas disponibles:
```powershell
(Invoke-WebRequest -Uri http://localhost:8080/actuator/prometheus).Content | Select-String "http_server_requests"
```

## ⚠️ Problemas comunes

### k6 no se encuentra
- Verifica que k6 está en el PATH
- Reinicia la terminal después de instalar
- En Windows, puede necesitar reiniciar el sistema

### Error de conexión a base de datos
- Verifica que MySQL/MongoDB están corriendo
- Revisa las credenciales en `application-staging.properties`
- Verifica que la base de datos existe

### Error 401/403 en las pruebas
- Verifica que el usuario `integrationuser` existe
- Verifica que el password es `password` (hash BCrypt incluido en el SQL)
- Verifica que el usuario tiene rol LECTURA o superior

### Las métricas no aparecen
- Verifica que Actuator está configurado en `application.properties`
- Verifica que los endpoints están expuestos: `management.endpoints.web.exposure.include=metrics,prometheus`
- Reinicia la aplicación después de cambiar configuración

## 📞 Siguiente paso

Una vez que tengas k6 instalado y la aplicación corriendo, ejecuta:

```powershell
cd performance-tests
k6 run k6-smoke-test.js
```

Esta es la prueba más rápida (5-10 minutos) y verifica que todo funciona correctamente.
