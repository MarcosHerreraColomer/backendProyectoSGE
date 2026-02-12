#!/bin/bash

# Script para configurar el entorno de pruebas de rendimiento
# Este script ayuda a preparar el entorno antes de ejecutar las pruebas

echo "=========================================="
echo "Configuración del Entorno de Pruebas"
echo "=========================================="
echo ""

# Verificar que k6 está instalado
if ! command -v k6 &> /dev/null; then
    echo "❌ k6 no está instalado"
    echo "Instala k6 desde: https://k6.io/docs/getting-started/installation/"
    exit 1
fi
echo "✅ k6 está instalado"

# Verificar que MySQL está disponible
if ! command -v mysql &> /dev/null; then
    echo "⚠️  mysql client no está instalado (opcional para scripts SQL)"
else
    echo "✅ mysql client está disponible"
fi

# Verificar que MongoDB está disponible
if ! command -v mongo &> /dev/null && ! command -v mongosh &> /dev/null; then
    echo "⚠️  mongo/mongosh client no está instalado (opcional para scripts JS)"
else
    echo "✅ mongo client está disponible"
fi

echo ""
echo "=========================================="
echo "Pasos para configurar el entorno:"
echo "=========================================="
echo ""
echo "1. Crear base de datos de staging en MySQL:"
echo "   CREATE DATABASE gestion_documental_staging;"
echo ""
echo "2. Generar datos de prueba en MySQL:"
echo "   mysql -u usuario -p gestion_documental_staging < generate-test-data.sql"
echo ""
echo "3. Generar datos de prueba en MongoDB:"
echo "   mongo gestion_documental_staging setup-mongodb-test-data.js"
echo "   O con mongosh:"
echo "   mongosh gestion_documental_staging setup-mongodb-test-data.js"
echo ""
echo "4. Configurar aplicación Spring Boot con perfil staging:"
echo "   mvn spring-boot:run -Dspring-boot.run.profiles=staging"
echo "   O exportar: export SPRING_PROFILES_ACTIVE=staging"
echo ""
echo "5. Verificar que la aplicación está corriendo:"
echo "   curl http://localhost:8080/health"
echo "   curl http://localhost:8080/actuator/health"
echo ""
echo "6. Verificar métricas de Prometheus:"
echo "   curl http://localhost:8080/actuator/prometheus | grep http_server_requests"
echo ""
echo "7. Ejecutar pruebas:"
echo "   ./run-all-tests.sh"
echo ""
echo "=========================================="
