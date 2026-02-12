# Plan de Pruebas de Eficacia y Rendimiento

Este directorio contiene las pruebas de rendimiento según el plan definido en `PruebasEficaciaRendimiento.pdf`.

## Requisitos Previos

1. **k6 instalado**: [Instrucciones de instalación](https://k6.io/docs/getting-started/installation/)
2. **Entorno de staging configurado** con:
   - MySQL con dataset realista (50k-500k filas)
   - MongoDB con documentos representativos
   - Aplicación Spring Boot corriendo en modo staging

## Configuración

### 1. Variables de Entorno

```bash
export BASE_URL=http://localhost:8080  # URL del backend en staging
```

### 2. Usuario de Prueba

Asegúrate de tener un usuario de prueba creado:
- Username: `integrationuser`
- Password: `password`
- Rol: `LECTURA` o superior

## Tipos de Pruebas

### A) Smoke Performance Test (5-10 min)
**Objetivo**: Verificar que todo mide y registra métricas, y no hay errores.

```bash
k6 run k6-smoke-test.js
```

- Usuarios: 1-2 concurrentes
- Verifica métricas básicas y ausencia de errores

### B) Baseline Test (10-15 min)
**Objetivo**: Establecer referencia de p95 y recursos.

```bash
k6 run k6-baseline-test.js
```

- Usuarios: 5 concurrentes
- Guarda referencia de p95 y recursos

### C) Load Test (20-30 min)
**Objetivo**: Cumplir p95 + errores < 1% con recursos estables.

```bash
k6 run k6-load-test.js
```

- Ramp-up: 0 → 50 usuarios (10 min)
- Mantener: 15 min
- Ramp-down: 5 min

### D) Stress Test (15-30 min)
**Objetivo**: Encontrar el límite y el cuello de botella.

```bash
k6 run k6-stress-test.js
```

- Escalones: 50 → 100 → 150 → 200 usuarios
- Identifica cuellos de botella (CPU, BD, pool, locks, índices)

### E) Spike Test (10-15 min)
**Objetivo**: Ver recuperación después de un pico de carga.

```bash
k6 run k6-spike-test.js
```

- 10 → 150 usuarios en 60 segundos
- Verifica que vuelve a p95 normal

### F) Soak Test (1-2 horas)
**Objetivo**: Detectar leaks, degradación, crecimiento de conexiones.

```bash
k6 run k6-soak-test.js
```

- 20 usuarios durante 1.5 horas
- Detecta memory leaks y degradación

## Métricas Objetivo

### Rendimiento
- **p95 endpoints críticos**: < 400 ms (lecturas) / < 700 ms (escrituras)
- **Errores (5xx + timeouts)**: < 1%
- **Throughput objetivo**: 100 req/s en lectura

### Eficiencia
- **CPU backend**: < 70% sostenido en carga
- **RAM estable**: Sin crecimiento continuo durante soak
- **MySQL**: Sin esperas altas por locks; conexiones no saturadas
- **MongoDB**: Latencia estable, sin picos por scans

## Instrumentación

### Spring Boot Actuator

Las métricas están disponibles en:
- `/actuator/metrics` - Todas las métricas
- `/actuator/prometheus` - Métricas en formato Prometheus
- `/actuator/health` - Health check

### Métricas Clave a Monitorear

1. **HTTP Server Requests**:
   - `http.server.requests` - Latencia por endpoint
   - Percentiles: p50, p95, p99

2. **HikariCP (MySQL)**:
   - `hikari.connections.active` - Conexiones activas
   - `hikari.connections.idle` - Conexiones idle
   - `hikari.connections.pending` - Threads esperando conexión

3. **JVM**:
   - `jvm.memory.used` - Memoria usada
   - `jvm.gc.pause` - Pausas de GC
   - `jvm.threads.live` - Threads activos

## Análisis de Resultados

### Durante las Pruebas

Monitorea en tiempo real:
```bash
# CPU y RAM
docker stats <container_id>

# Métricas de Actuator
curl http://localhost:8080/actuator/prometheus | grep http_server_requests

# MySQL conexiones
mysql> SHOW PROCESSLIST;
mysql> SHOW STATUS LIKE 'Threads_connected';
```

### Después de las Pruebas

1. **Revisar reportes de k6**: Los resultados se muestran en consola
2. **Exportar métricas**: k6 puede exportar a InfluxDB/Prometheus
3. **Analizar logs**:
   - MySQL slow query log
   - MongoDB profiler
   - Logs de aplicación

## Checklist de Revisión

### MySQL
- [ ] Consultas lentas identificadas
- [ ] Índices creados donde faltan
- [ ] N+1 queries evitadas
- [ ] Locks revisados en escrituras concurrentes
- [ ] Pool Hikari no se agota
- [ ] Paginación correcta (LIMIT/OFFSET)

### MongoDB
- [ ] Sin COLLSCAN (scans completos)
- [ ] Índices compuestos para filtros + sort
- [ ] Proyecciones adecuadas (no traer campos innecesarios)
- [ ] Tamaño de documentos optimizado

### Mixto (MySQL + Mongo)
- [ ] Endpoints que combinan ambos optimizados
- [ ] Cacheo implementado donde aplica

## Entregable Final

Después de ejecutar todas las pruebas, generar un informe con:

1. **Tabla de métricas**: p95/p99 y errores por endpoint (baseline vs load)
2. **Gráficas**: CPU/RAM, heap/GC, conexiones MySQL, ops Mongo
3. **Top 3 cuellos de botella** y acciones:
   - Índices (MySQL/Mongo)
   - Optimización de queries (evitar N+1)
   - Ajuste pools/timeouts
   - Paginación/proyecciones

## Ejecución Completa

Para ejecutar todas las pruebas en secuencia:

```bash
#!/bin/bash
echo "1. Smoke Test..."
k6 run k6-smoke-test.js

echo "2. Baseline Test..."
k6 run k6-baseline-test.js

echo "3. Load Test..."
k6 run k6-load-test.js

echo "4. Stress Test..."
k6 run k6-stress-test.js

echo "5. Spike Test..."
k6 run k6-spike-test.js

echo "6. Soak Test (largo)..."
k6 run k6-soak-test.js
```

## Notas

- Ajusta los thresholds según tus necesidades específicas
- Los tiempos de sleep entre requests pueden ajustarse según el comportamiento observado
- Para producción, considera ejecutar estas pruebas en horarios de bajo tráfico
