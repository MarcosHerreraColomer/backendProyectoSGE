-- Script para crear y configurar la base de datos de staging
-- Ejecutar como administrador MySQL: mysql -u root -p < setup-staging-database.sql

-- Crear base de datos de staging
CREATE DATABASE IF NOT EXISTS gestion_documental_staging
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

-- Usar la base de datos
USE gestion_documental_staging;

-- Verificar que se creó correctamente
SELECT 'Base de datos gestion_documental_staging creada exitosamente' AS Status;
