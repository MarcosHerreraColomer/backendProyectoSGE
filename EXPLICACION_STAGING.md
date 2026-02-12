# ¿Qué es Staging? Explicación Simple

## 🎯 Concepto Básico

**Staging** es un entorno de pruebas que es una **copia casi exacta de producción**, pero separado de tu entorno de desarrollo normal.

### Los 3 Entornos Típicos:

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ Desarrollo  │ -> │   Staging   │ -> │ Producción  │
│  (local)    │    │  (pruebas)  │    │  (real)     │
└─────────────┘    └─────────────┘    └─────────────┘
```

1. **Desarrollo**: Tu entorno normal donde trabajas día a día
2. **Staging**: Entorno para pruebas serias (rendimiento, carga, etc.)
3. **Producción**: El entorno real que usan los usuarios

## 🤔 ¿Por qué usar Staging para Pruebas de Rendimiento?

### ❌ Problemas de probar en Desarrollo:

- **Datos pequeños**: Tu base de datos de desarrollo probablemente tiene pocos datos (10-100 proyectos)
- **No es realista**: Las pruebas de rendimiento necesitan datos realistas (50k-500k proyectos)
- **Riesgo**: Puedes romper tus datos de desarrollo
- **Configuración diferente**: Puede tener configuraciones de desarrollo que afecten el rendimiento

### ✅ Ventajas de Staging:

- **Datos realistas**: Puedes llenar la BD con muchos datos sin afectar desarrollo
- **Configuración similar a producción**: Más parecido a cómo funcionará en producción
- **Seguro**: Si algo se rompe, no afecta tu trabajo diario
- **Métricas precisas**: Los resultados de rendimiento serán más confiables

## 📋 ¿Qué Necesitas Hacer?

### Opción 1: Usar Staging (Recomendado para pruebas serias)

#### Paso 1: Crear base de datos separada

```sql
-- En MySQL, crea una base de datos nueva:
CREATE DATABASE gestion_documental_staging;
```

#### Paso 2: Configurar application-staging.properties

Edita `src/main/resources/application-staging.properties` y pon tus credenciales:

```properties
# Cambia estas líneas con tus datos:
spring.datasource.url=jdbc:mysql://localhost:3306/gestion_documental_staging?...
spring.datasource.username=sge  # Tu usuario MySQL
spring.datasource.password=Sge12345!  # Tu contraseña MySQL

spring.data.mongodb.uri=mongodb://localhost:27017/gestion_documental_staging
```

#### Paso 3: Generar datos de prueba (OPCIONAL pero recomendado)

```powershell
# Esto creará 100,000 proyectos en la BD de staging
mysql -u sge -p gestion_documental_staging < performance-tests/generate-test-data.sql
```

#### Paso 4: Iniciar aplicación con perfil staging

```powershell
mvn spring-boot:run -Dspring-boot.run.profiles=staging
```

### Opción 2: NO usar Staging (Más simple, pero menos realista)

**Puedes ejecutar las pruebas directamente en tu entorno de desarrollo normal:**

```powershell
# Simplemente inicia tu aplicación normal:
mvn spring-boot:run

# Y ejecuta las pruebas:
cd performance-tests
k6 run k6-smoke-test.js
```

**Ventajas:**
- ✅ Más simple, no necesitas crear nada nuevo
- ✅ Funciona inmediatamente

**Desventajas:**
- ⚠️ Datos pequeños = resultados menos realistas
- ⚠️ Puede afectar tus datos de desarrollo

## 🔍 Diferencias Clave entre Desarrollo y Staging

| Aspecto | Desarrollo (normal) | Staging |
|--------|---------------------|---------|
| **Base de datos** | `gestion_documental` | `gestion_documental_staging` |
| **Datos** | Pocos (tus datos de trabajo) | Muchos (100k+ proyectos) |
| **Logs SQL** | `show-sql=true` (muestra queries) | `show-sql=false` (más rápido) |
| **Métricas** | Básicas | Completas (Prometheus, etc.) |
| **Propósito** | Trabajar día a día | Probar rendimiento |

## 💡 Mi Recomendación

### Para empezar rápido (HOY):
**NO uses staging**, simplemente ejecuta las pruebas en tu entorno normal:

```powershell
# 1. Inicia tu app normal
mvn spring-boot:run

# 2. En otra terminal, ejecuta smoke test (solo 5-10 min)
cd performance-tests
k6 run k6-smoke-test.js
```

Esto te dará una idea de cómo funcionan las pruebas.

### Para pruebas serias (DESPUÉS):
Cuando quieras hacer pruebas más realistas, configura staging:

1. Crea la BD de staging
2. Genera datos de prueba (100k proyectos)
3. Configura `application-staging.properties`
4. Ejecuta pruebas con perfil staging

## 🎯 Resumen Simple

**Staging = Entorno separado para pruebas serias**

- **¿Es obligatorio?** NO, puedes probar en desarrollo normal
- **¿Es recomendado?** SÍ, para pruebas de rendimiento realistas
- **¿Puedo empezar sin él?** SÍ, perfectamente

## 🚀 Próximo Paso

Como tienes k6 instalado, puedes empezar AHORA mismo sin staging:

```powershell
# Terminal 1: Inicia tu aplicación
mvn spring-boot:run

# Terminal 2: Ejecuta la primera prueba (5-10 minutos)
cd performance-tests
k6 run k6-smoke-test.js
```

¿Quieres empezar con la prueba simple ahora, o prefieres configurar staging primero?
