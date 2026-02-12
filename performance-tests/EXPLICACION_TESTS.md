# Guía Explicativa de Pruebas de Rendimiento

Este documento explica en detalle cada tipo de prueba de rendimiento implementada, sus objetivos, métricas esperadas y cómo interpretar los resultados.

---

## 📋 Índice

1. [Smoke Test](#1-smoke-test)
2. [Baseline Test](#2-baseline-test)
3. [Load Test](#3-load-test)
4. [Stress Test](#4-stress-test)
5. [Spike Test](#5-spike-test)
6. [Soak Test](#6-soak-test)
7. [Orden de Ejecución Recomendado](#orden-de-ejecución-recomendado)
8. [Interpretación de Resultados](#interpretación-de-resultados)

---

## 1. Smoke Test

**Archivo:** `k6-smoke-test.js`

### 🎯 Objetivo

Verificar que la aplicación funciona correctamente bajo carga mínima y que todas las métricas se están registrando adecuadamente. Es la primera prueba que debes ejecutar para validar que el entorno de pruebas está configurado correctamente.

### 📊 Configuración

- **Duración total:** ~8 minutos
- **Usuarios concurrentes:** 1-2 usuarios
- **Etapas:**
  - Ramp-up: 2 minutos hasta 1 usuario
  - Mantenimiento: 5 minutos con 2 usuarios
  - Ramp-down: 1 minuto hasta 0 usuarios

### 🔍 Operaciones Probadas

1. **Health Check** (`GET /health`)
   - Verifica que el endpoint público responde correctamente
   - Tiempo esperado: < 200ms

2. **Login** (`POST /api/auth/login`)
   - Autenticación del usuario de pruebas
   - Tiempo esperado: < 500ms
   - Debe retornar un token JWT válido

3. **Listado de Proyectos** (`GET /api/projects`)
   - Lectura de datos desde MySQL
   - Tiempo esperado: < 400ms

4. **Búsqueda** (`GET /api/projects/search?keyword=test`)
   - Consulta con filtros en MySQL
   - Tiempo esperado: < 400ms

### ✅ Criterios de Éxito

- **p95 de duración HTTP:** < 400ms
- **p99 de duración HTTP:** < 1000ms
- **Tasa de errores:** < 1%
- **Tasa de requests fallidos:** < 1%
- **Todos los checks deben pasar:** 100%

### ⚠️ Qué Buscar

- **Si falla:** El entorno no está configurado correctamente o la aplicación no está corriendo
- **Si hay errores de autenticación:** Verificar que el usuario `integrationuser` existe en la base de datos
- **Si los tiempos son muy altos:** Puede indicar problemas de conectividad o configuración de base de datos

### 📈 Cuándo Ejecutar

- **Antes de cualquier otra prueba** para validar el setup
- Después de cambios en la configuración del entorno
- Como parte de un pipeline CI/CD para validación rápida

---

## 2. Baseline Test

**Archivo:** `k6-baseline-test.js`

### 🎯 Objetivo

Establecer una línea base de rendimiento con carga normal. Los resultados de esta prueba servirán como referencia para comparar el rendimiento en pruebas futuras y detectar regresiones.

### 📊 Configuración

- **Duración total:** ~14 minutos
- **Usuarios concurrentes:** 5 usuarios
- **Etapas:**
  - Ramp-up: 2 minutos hasta 5 usuarios
  - Mantenimiento: 10 minutos con 5 usuarios
  - Ramp-down: 2 minutos hasta 0 usuarios

### 🔍 Operaciones Probadas

1. **Login** (cada iteración)
   - Autenticación y obtención de token
   - Métrica personalizada: `login_duration`

2. **Listado de Proyectos** (60% de probabilidad)
   - Lectura principal de datos
   - Métrica personalizada: `projects_list_duration`

3. **Búsqueda** (15% de probabilidad)
   - Consultas con filtros
   - Métrica personalizada: `search_duration`

4. **Detalle de Proyecto** (30% de probabilidad)
   - Lectura de un proyecto específico
   - Métrica personalizada: `project_detail_duration`

### ✅ Criterios de Éxito

- **http_req_duration p95:** < 400ms
- **http_req_duration p99:** < 1000ms
- **login_duration p95:** < 500ms
- **projects_list_duration p95:** < 400ms
- **search_duration p95:** < 400ms
- **Tasa de errores:** < 1%

### 📊 Métricas Clave a Documentar

Después de ejecutar esta prueba, **documenta** los siguientes valores para usarlos como referencia:

- p95 y p99 de `http_req_duration`
- p95 de `login_duration`
- p95 de `projects_list_duration`
- p95 de `search_duration`
- Tasa de errores promedio
- Requests por segundo (RPS)

### ⚠️ Qué Buscar

- **Valores consistentes:** Los tiempos deben ser relativamente estables durante toda la prueba
- **Sin degradación:** Los tiempos no deben aumentar significativamente hacia el final
- **Errores mínimos:** Cualquier error debe ser investigado

### 📈 Cuándo Ejecutar

- **Después del Smoke Test** para establecer la línea base
- Antes de hacer cambios importantes en el código
- Después de optimizaciones para comparar mejoras
- Regularmente (semanal/mensual) para detectar regresiones

---

## 3. Load Test

**Archivo:** `k6-load-test.js`

### 🎯 Objetivo

Verificar que la aplicación puede manejar la carga esperada en producción manteniendo los tiempos de respuesta aceptables y con una tasa de errores mínima. Esta prueba simula condiciones normales de uso.

### 📊 Configuración

- **Duración total:** ~30 minutos
- **Usuarios concurrentes:** 50 usuarios
- **Etapas:**
  - Ramp-up: 10 minutos hasta 50 usuarios
  - Mantenimiento: 15 minutos con 50 usuarios
  - Ramp-down: 5 minutos hasta 0 usuarios

### 🔍 Distribución de Operaciones

Simula un patrón de uso realista:

- **60% Lecturas:** Listado y detalle de proyectos
- **15% Búsquedas:** Consultas con filtros y keywords
- **20% Login/Perfil:** Autenticación y carga de perfil
- **5% Escrituras:** Creación y actualización de proyectos

### 🔍 Operaciones Probadas

1. **Login** (siempre)
   - Métrica: `login_duration`

2. **Listado de Proyectos** (60% probabilidad)
   - Métrica: `projects_list_duration`
   - A veces incluye detalle de proyecto (30% sub-probabilidad)

3. **Búsqueda** (15% probabilidad)
   - Búsqueda por keywords: 'test', 'proyecto', 'IT', 'I+D', 'investigacion'
   - Métrica: `search_duration`

4. **Creación de Proyecto** (5% probabilidad)
   - Métrica: `project_create_duration`

5. **Actualización de Proyecto** (5% probabilidad)
   - Métrica: `project_update_duration`

### ✅ Criterios de Éxito

- **http_req_duration p95:** < 400ms
- **http_req_duration p99:** < 700ms
- **login_duration p95:** < 500ms
- **projects_list_duration p95:** < 400ms
- **search_duration p95:** < 400ms
- **project_create_duration p95:** < 700ms
- **project_update_duration p95:** < 700ms
- **Tasa de errores:** < 1%

### ⚠️ Qué Buscar

- **Estabilidad:** Los tiempos deben mantenerse estables durante toda la prueba
- **Recursos del sistema:** Monitorear CPU, memoria, conexiones de BD, pool de conexiones
- **Sin degradación gradual:** Los tiempos no deben aumentar progresivamente
- **Errores de timeout:** Pueden indicar problemas de pool de conexiones o locks en BD

### 📈 Cuándo Ejecutar

- **Después del Baseline Test** para validar carga normal
- Antes de despliegues a producción
- Después de cambios que afecten rendimiento
- Como parte de pruebas de aceptación de rendimiento

---

## 4. Stress Test

**Archivo:** `k6-stress-test.js`

### 🎯 Objetivo

Encontrar el límite máximo de carga que la aplicación puede manejar y identificar los cuellos de botella (CPU, memoria, base de datos, pool de conexiones, locks, índices). Esta prueba busca intencionalmente llevar el sistema más allá de su capacidad normal.

### 📊 Configuración

- **Duración total:** ~25 minutos
- **Usuarios concurrentes:** Escalones progresivos hasta 200 usuarios
- **Etapas:**
  - Escalón 1: 5 minutos con 50 usuarios
  - Escalón 2: 5 minutos con 100 usuarios
  - Escalón 3: 5 minutos con 150 usuarios
  - Escalón 4: 5 minutos con 200 usuarios (hasta degradación)
  - Ramp-down: 5 minutos hasta 0 usuarios

### 🔍 Distribución de Operaciones

- **60% Lecturas:** Listado de proyectos
- **15% Búsquedas:** Consultas con filtros
- **15% Detalle:** Lectura de proyecto específico
- **10% Escrituras:** Creación de proyectos (más escrituras para probar locks)

### ✅ Criterios de Éxito (Más Permisivos)

- **http_req_duration p95:** < 1000ms (más permisivo que load test)
- **http_req_duration p99:** < 2000ms
- **Tasa de errores:** < 5% (aceptable en estrés)

### 🔍 Qué Identificar

Esta prueba está diseñada para encontrar problemas, no para pasar todos los thresholds. Busca:

1. **Punto de Degradación:**
   - ¿En qué escalón (50, 100, 150, 200 usuarios) empiezan a aumentar significativamente los tiempos?
   - ¿Cuándo empiezan a aparecer errores?

2. **Cuellos de Botella:**
   - **CPU:** ¿Se satura el procesador?
   - **Memoria:** ¿Hay memory leaks o consumo excesivo?
   - **Base de Datos:**
     - ¿Se agotan las conexiones del pool?
     - ¿Hay locks o deadlocks?
     - ¿Las consultas se vuelven lentas?
   - **Índices:** ¿Faltan índices en consultas frecuentes?

3. **Comportamiento del Sistema:**
   - ¿El sistema se recupera después del estrés?
   - ¿Hay degradación gradual o fallo abrupto?

### ⚠️ Qué Buscar

- **Aumento progresivo de tiempos:** Indica que el sistema está llegando a su límite
- **Errores de conexión:** Pool de conexiones agotado
- **Timeouts:** Consultas que tardan demasiado
- **Errores 500:** Problemas en el servidor (excepciones no manejadas)
- **Degradación después del pico:** Indica problemas de recuperación

### 📈 Cuándo Ejecutar

- **Después del Load Test** para encontrar límites
- Antes de planificar escalamiento horizontal
- Para identificar optimizaciones necesarias
- Cuando necesites conocer la capacidad máxima del sistema

### 📝 Resultados Esperados

Es **normal** que esta prueba falle algunos thresholds. Lo importante es:
- Documentar en qué punto falla
- Identificar qué componente falla primero
- Usar esta información para optimizar

---

## 5. Spike Test

**Archivo:** `k6-spike-test.js`

### 🎯 Objetivo

Verificar que la aplicación puede recuperarse después de un pico súbito de carga. Simula situaciones reales como eventos promocionales, noticias virales, o ataques DDoS leves.

### 📊 Configuración

- **Duración total:** ~14 minutos
- **Usuarios concurrentes:** Pico de 10 → 150 usuarios en 1 minuto
- **Etapas:**
  - Baseline: 1 minuto con 10 usuarios
  - **SPIKE:** 1 minuto aumentando de 10 a 150 usuarios (aumento súbito)
  - Mantenimiento del pico: 5 minutos con 150 usuarios
  - Reducción: 2 minutos reduciendo a 10 usuarios
  - Verificación de recuperación: 5 minutos con 10 usuarios

### 🔍 Operaciones Probadas

- **60% Lecturas:** Listado de proyectos
- **15% Búsquedas:** Consultas con filtros
- **25% Detalle:** Lectura de proyecto específico

### ✅ Criterios de Éxito

- **http_req_duration p95:** < 500ms (después de la recuperación)
- **Tasa de errores:** < 2% (durante el spike puede ser mayor)

### 🔍 Qué Evaluar

1. **Comportamiento Durante el Spike:**
   - ¿Cómo responde el sistema al aumento súbito?
   - ¿Cuántos errores se producen?
   - ¿Los tiempos aumentan significativamente?

2. **Recuperación:**
   - **Lo más importante:** ¿El sistema vuelve a los tiempos normales después de reducir la carga?
   - ¿Cuánto tiempo tarda en recuperarse?
   - ¿Hay degradación residual?

3. **Estabilidad Post-Recuperación:**
   - ¿Los tiempos se mantienen estables en el baseline?
   - ¿No hay memory leaks o conexiones colgadas?

### ⚠️ Qué Buscar

- **Falta de recuperación:** Si los tiempos no vuelven a la normalidad, indica problemas de recursos no liberados
- **Degradación gradual:** Si los tiempos aumentan progresivamente después del spike
- **Errores persistentes:** Si continúan errores después de reducir la carga

### 📈 Cuándo Ejecutar

- **Después del Load Test** para validar recuperación
- Antes de eventos que puedan generar picos de tráfico
- Para validar estrategias de rate limiting o autoscaling
- Para probar la resiliencia del sistema

### 📝 Resultados Esperados

- Durante el spike, es aceptable que los tiempos aumenten y haya algunos errores
- **Lo crítico:** El sistema debe recuperarse completamente después del spike

---

## 6. Soak Test

**Archivo:** `k6-soak-test.js`

### 🎯 Objetivo

Detectar problemas que solo aparecen con el tiempo: memory leaks, degradación gradual, crecimiento de conexiones de base de datos, colas que crecen, y otros problemas de estabilidad a largo plazo.

### 📊 Configuración

- **Duración total:** ~100 minutos (1 hora 40 minutos)
- **Usuarios concurrentes:** 20 usuarios (30-40% de la carga objetivo)
- **Etapas:**
  - Ramp-up: 5 minutos hasta 20 usuarios
  - **Mantenimiento:** 90 minutos (1.5 horas) con 20 usuarios
  - Ramp-down: 5 minutos hasta 0 usuarios

### 🔍 Distribución de Operaciones

- **60% Lecturas:** Listado de proyectos
- **15% Búsquedas:** Consultas con filtros
- **20% Detalle:** Lectura de proyecto específico
- **5% Escrituras:** Creación ocasional de proyectos

### ✅ Criterios de Éxito

- **http_req_duration p95:** < 400ms (debe mantenerse estable)
- **http_req_duration p99:** < 700ms
- **Tasa de errores:** < 1%
- **Sin degradación gradual:** Los tiempos no deben aumentar con el tiempo

### 🔍 Qué Detectar

Esta prueba busca problemas que solo aparecen con el tiempo:

1. **Memory Leaks:**
   - ¿El consumo de memoria aumenta gradualmente?
   - ¿Hay objetos que no se liberan?

2. **Conexiones de Base de Datos:**
   - ¿El número de conexiones activas crece?
   - ¿Se agotan las conexiones del pool?

3. **Degradación de Rendimiento:**
   - ¿Los tiempos aumentan gradualmente?
   - ¿Las consultas se vuelven más lentas con el tiempo?

4. **Problemas de Recursos:**
   - ¿Hay file handles abiertos que no se cierran?
   - ¿Las colas crecen sin límite?

### ⚠️ Qué Buscar

- **Tendencia creciente en tiempos:** Si p95 aumenta gradualmente, hay un problema
- **Aumento de memoria:** Memory leak detectado
- **Crecimiento de conexiones:** Pool de conexiones no se está liberando correctamente
- **Errores que aparecen tarde:** Problemas que solo se manifiestan después de tiempo

### 📈 Cuándo Ejecutar

- **Después de todas las otras pruebas** para validar estabilidad
- Antes de despliegues a producción
- Cuando sospeches memory leaks o problemas de recursos
- Para validar que el sistema puede funcionar durante horas sin degradación

### 📝 Resultados Esperados

- Los tiempos deben mantenerse **estables** durante toda la prueba
- No debe haber tendencias crecientes en ninguna métrica
- El sistema debe poder funcionar indefinidamente sin degradación

---

## Orden de Ejecución Recomendado

Ejecuta las pruebas en este orden para obtener información progresiva:

```
1. Smoke Test          → Validar setup básico (8 min)
   ↓
2. Baseline Test       → Establecer línea base (14 min)
   ↓
3. Load Test           → Validar carga normal (30 min)
   ↓
4. Stress Test         → Encontrar límites (25 min)
   ↓
5. Spike Test          → Validar recuperación (14 min)
   ↓
6. Soak Test           → Validar estabilidad (100 min)
```

**Tiempo total:** ~3 horas 11 minutos

### Ejecución Rápida (Solo Validación Básica)

Si necesitas una validación rápida:

```
1. Smoke Test          → 8 min
2. Baseline Test       → 14 min
3. Load Test           → 30 min
```

**Tiempo total:** ~52 minutos

---

## Interpretación de Resultados

### ✅ Prueba Exitosa

Una prueba es exitosa cuando:
- Todos los thresholds se cumplen
- Los tiempos son estables (sin tendencias crecientes)
- La tasa de errores está dentro de los límites
- No hay degradación gradual

### ⚠️ Prueba con Advertencias

Una prueba tiene advertencias cuando:
- Algunos thresholds se cumplen marginalmente
- Hay picos ocasionales pero se recuperan
- La tasa de errores está cerca del límite pero dentro

**Acción:** Investigar y optimizar, pero no bloquea el despliegue.

### ❌ Prueba Fallida

Una prueba falla cuando:
- Los thresholds no se cumplen consistentemente
- Hay degradación gradual
- La tasa de errores excede los límites
- El sistema no se recupera después de picos

**Acción:** **NO desplegar** hasta resolver los problemas.

### 📊 Métricas Clave a Monitorear

Durante todas las pruebas, monitorea:

1. **Tiempos de Respuesta:**
   - p50 (mediana)
   - p95 (percentil 95)
   - p99 (percentil 99)
   - Máximo

2. **Tasa de Errores:**
   - Errores HTTP (4xx, 5xx)
   - Timeouts
   - Errores de conexión

3. **Throughput:**
   - Requests por segundo (RPS)
   - Requests totales

4. **Recursos del Sistema:**
   - CPU (%)
   - Memoria (MB/GB)
   - Conexiones de BD activas
   - Tamaño del pool de conexiones

### 🔍 Análisis de Resultados

1. **Compara con Baseline:**
   - ¿Los tiempos aumentaron desde el baseline?
   - ¿Hay regresiones?

2. **Busca Patrones:**
   - ¿Hay degradación gradual?
   - ¿Los errores aparecen en momentos específicos?
   - ¿Hay correlación con carga?

3. **Identifica Cuellos de Botella:**
   - ¿Qué operación es la más lenta?
   - ¿Dónde está el límite?

---

## 📝 Notas Finales

- **Documenta siempre los resultados:** Guarda los resultados del Baseline Test para comparar en el futuro
- **Ejecuta en entorno aislado:** No ejecutes estas pruebas en producción
- **Monitorea recursos:** Usa herramientas como Prometheus, Grafana, o el Actuator de Spring Boot
- **Itera:** Usa los resultados para optimizar y vuelve a ejecutar las pruebas

---

## 🚀 Comandos Rápidos

```powershell
# Ejecutar un test específico
.\ejecutar-k6.ps1 -TestScript "k6-smoke-test.js"

# Ejecutar todos los tests en secuencia
.\run-all-tests.ps1

# Ejecutar con URL personalizada
.\ejecutar-k6.ps1 -TestScript "k6-load-test.js" -BaseUrl "http://localhost:8080"
```

---

**Última actualización:** Febrero 2026
