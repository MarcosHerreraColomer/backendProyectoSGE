#!/bin/bash

# Script para ejecutar todas las pruebas de rendimiento en secuencia
# Uso: ./run-all-tests.sh [BASE_URL]

BASE_URL=${1:-http://localhost:8080}
export BASE_URL

echo "=========================================="
echo "Plan de Pruebas de Rendimiento"
echo "Base URL: $BASE_URL"
echo "=========================================="
echo ""

echo "1. Smoke Performance Test (5-10 min)..."
k6 run k6-smoke-test.js
echo ""

echo "2. Baseline Test (10-15 min)..."
k6 run k6-baseline-test.js
echo ""

echo "3. Load Test (20-30 min)..."
k6 run k6-load-test.js
echo ""

echo "4. Stress Test (15-30 min)..."
k6 run k6-stress-test.js
echo ""

echo "5. Spike Test (10-15 min)..."
k6 run k6-spike-test.js
echo ""

echo "6. Soak Test (1-2 horas) - OPCIONAL..."
read -p "¿Ejecutar Soak Test? (s/n): " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Ss]$ ]]; then
    k6 run k6-soak-test.js
fi

echo ""
echo "=========================================="
echo "Todas las pruebas completadas"
echo "=========================================="
