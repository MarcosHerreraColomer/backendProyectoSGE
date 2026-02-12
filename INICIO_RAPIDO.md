# 🚀 Inicio Rápido - Pruebas de Rendimiento

## ⚠️ IMPORTANTE: Ejecutar desde el directorio correcto

**Maven debe ejecutarse desde el directorio raíz del proyecto** (donde está `pom.xml`)

## 📍 Paso 1: Ir al directorio raíz

```powershell
cd C:\Users\PC\Proyecto SGE final\backend
```

**NO ejecutes desde `performance-tests`** - Maven no encontrará el `pom.xml`

## 🎯 Paso 2: Iniciar aplicación en staging

```powershell
# Configurar perfil staging
$env:SPRING_PROFILES_ACTIVE='staging'

# Iniciar aplicación
mvn spring-boot:run
```

**Espera a ver:** `Started GestionDocumentalApplication`

## ✅ Paso 3: Verificar (en otra terminal)

```powershell
Invoke-WebRequest -Uri http://localhost:8080/health
```

## 🧪 Paso 4: Ejecutar primera prueba (en otra terminal)

```powershell
cd C:\Users\PC\Proyecto SGE final\backend\performance-tests
k6 run k6-smoke-test.js
```

## 🔧 Solución Rápida Completa

```powershell
# Terminal 1: Aplicación
cd C:\Users\PC\Proyecto SGE final\backend
$env:SPRING_PROFILES_ACTIVE='staging'
mvn spring-boot:run

# Terminal 2: Pruebas (después de que inicie la app)
cd C:\Users\PC\Proyecto SGE final\backend\performance-tests
k6 run k6-smoke-test.js
```

## 📝 Recordatorio

- ✅ **Directorio raíz** para `mvn`: `C:\Users\PC\Proyecto SGE final\backend`
- ✅ **Directorio performance-tests** para `k6`: `C:\Users\PC\Proyecto SGE final\backend\performance-tests`

¡Listo para comenzar! 🎉
