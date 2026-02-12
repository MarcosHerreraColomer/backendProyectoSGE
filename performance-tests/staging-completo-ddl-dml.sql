-- =============================================================================
-- Script SQL Completo para Staging: DDL + DML
-- Base de datos: gestion_documental_staging
-- Objetivo: Crear estructura completa y datos de prueba realistas
-- =============================================================================
-- Uso: Get-Content performance-tests/staging-completo-ddl-dml.sql | mysql -u usuario -p
-- =============================================================================

-- =============================================================================
-- PARTE 1: DDL - Data Definition Language (Estructura)
-- =============================================================================

-- Crear base de datos si no existe
CREATE DATABASE IF NOT EXISTS gestion_documental_staging
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

-- Usar la base de datos
USE gestion_documental_staging;

-- Eliminar tablas si existen (en orden inverso de dependencias)
DROP TABLE IF EXISTS document_metadata;
DROP TABLE IF EXISTS project_keywords;
DROP TABLE IF EXISTS projects;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS roles;

-- -----------------------------------------------------------------------------
-- Tabla: roles
-- Descripción: Roles del sistema (ADMIN, LECTURA, ESCRITURA, AUDITOR)
-- -----------------------------------------------------------------------------
CREATE TABLE roles (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name ENUM('ADMIN', 'LECTURA', 'ESCRITURA', 'AUDITOR') NOT NULL UNIQUE,
    INDEX idx_role_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- Tabla: users
-- Descripción: Usuarios del sistema
-- -----------------------------------------------------------------------------
CREATE TABLE users (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL COMMENT 'Password hasheado con BCrypt',
    email VARCHAR(255) NOT NULL,
    role_id BIGINT NOT NULL,
    FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE RESTRICT,
    INDEX idx_username (username),
    INDEX idx_email (email),
    INDEX idx_role_id (role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- Tabla: projects
-- Descripción: Proyectos del sistema
-- -----------------------------------------------------------------------------
CREATE TABLE projects (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(255) NOT NULL,
    codigo VARCHAR(100) NOT NULL UNIQUE,
    tipo ENUM('IT', 'I_D', 'IT_I_D') NOT NULL,
    activo BOOLEAN DEFAULT TRUE,
    fecha_creacion DATETIME DEFAULT CURRENT_TIMESTAMP,
    fecha_inicio DATE,
    fecha_fin DATE,
    calificacion ENUM('BAJA', 'MEDIA', 'ALTA'),
    bajada_calificacion BOOLEAN DEFAULT FALSE,
    auditor_id BIGINT NULL,
    en_cooperacion BOOLEAN DEFAULT FALSE,
    fases INT DEFAULT 0,
    FOREIGN KEY (auditor_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_codigo (codigo),
    INDEX idx_activo (activo),
    INDEX idx_tipo (tipo),
    INDEX idx_calificacion (calificacion),
    INDEX idx_fecha_creacion (fecha_creacion),
    INDEX idx_auditor_id (auditor_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- Tabla: project_keywords
-- Descripción: Palabras clave asociadas a proyectos (relación muchos a muchos)
-- -----------------------------------------------------------------------------
CREATE TABLE project_keywords (
    project_id BIGINT NOT NULL,
    keyword VARCHAR(255) NOT NULL,
    PRIMARY KEY (project_id, keyword),
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    INDEX idx_keyword (keyword)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- Tabla: document_metadata
-- Descripción: Metadatos de documentos asociados a proyectos
-- -----------------------------------------------------------------------------
CREATE TABLE document_metadata (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    project_id BIGINT NOT NULL,
    tipo VARCHAR(100),
    file_id VARCHAR(255) COMMENT 'ID del archivo en GridFS (MongoDB)',
    FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
    INDEX idx_project_id (project_id),
    INDEX idx_tipo (tipo),
    INDEX idx_file_id (file_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- PARTE 2: DML - Data Manipulation Language (Datos de Prueba)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Insertar Roles
-- -----------------------------------------------------------------------------
INSERT INTO roles (name) VALUES
('ADMIN'),
('LECTURA'),
('ESCRITURA'),
('AUDITOR');

-- -----------------------------------------------------------------------------
-- Insertar Usuarios de Prueba (100 usuarios)
-- Password hash para "password": $2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy
-- -----------------------------------------------------------------------------
INSERT INTO users (username, password, email, role_id)
SELECT 
    CONCAT('user', n) as username,
    '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy' as password,
    CONCAT('user', n, '@test.com') as email,
    CASE 
        WHEN n % 10 = 0 THEN 1  -- 10% ADMIN (10 usuarios)
        WHEN n % 10 IN (1,2) THEN 2  -- 20% ESCRITURA (20 usuarios)
        WHEN n % 10 IN (3,4,5,6,7) THEN 3  -- 50% LECTURA (50 usuarios)
        ELSE 4  -- 20% AUDITOR (20 usuarios)
    END as role_id
FROM (
    SELECT @row := @row + 1 as n
    FROM (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t1,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t2,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t3,
         (SELECT @row := 0) r
    LIMIT 100
) numbers;

-- Usuario específico para pruebas de carga (integrationuser)
INSERT INTO users (username, password, email, role_id)
VALUES ('integrationuser', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'integration@test.com', 3)
ON DUPLICATE KEY UPDATE username = username;

-- Crear tabla temporal con IDs de auditores numerados para facilitar la asignación
SET @auditor_count = 0;
CREATE TEMPORARY TABLE temp_auditors AS
SELECT id, (@auditor_count := @auditor_count + 1) - 1 as rn
FROM users
WHERE role_id = 4
ORDER BY id;

SET @auditor_total = (SELECT COUNT(*) FROM temp_auditors);

-- -----------------------------------------------------------------------------
-- Insertar Proyectos (100,000 proyectos para pruebas de rendimiento)
-- -----------------------------------------------------------------------------
INSERT INTO projects (
    nombre, codigo, tipo, activo, fecha_creacion, fecha_inicio, fecha_fin,
    calificacion, en_cooperacion, fases, auditor_id
)
SELECT 
    CONCAT('Proyecto ', n) as nombre,
    CONCAT('PROJ-', LPAD(n, 6, '0')) as codigo,
    CASE (n % 3)
        WHEN 0 THEN 'IT'
        WHEN 1 THEN 'I_D'
        ELSE 'IT_I_D'
    END as tipo,
    CASE (n % 10)
        WHEN 0 THEN FALSE  -- 10% inactivos
        ELSE TRUE
    END as activo,
    DATE_SUB(NOW(), INTERVAL MOD(n * 7, 365) DAY) as fecha_creacion,
    DATE_SUB(NOW(), INTERVAL MOD(n * 11, 180) DAY) as fecha_inicio,
    DATE_ADD(NOW(), INTERVAL MOD(n * 13, 365) DAY) as fecha_fin,
    CASE (n % 3)
        WHEN 0 THEN 'BAJA'
        WHEN 1 THEN 'MEDIA'
        ELSE 'ALTA'
    END as calificacion,
    CASE (n % 5)
        WHEN 0 THEN TRUE  -- 20% en cooperación
        ELSE FALSE
    END as en_cooperacion,
    MOD(n * 3, 5) as fases,
    CASE (n % 10)
        WHEN 0 THEN (
            SELECT id FROM temp_auditors 
            WHERE rn = MOD(n DIV 10, @auditor_total)
            LIMIT 1
        )
        ELSE NULL
    END as auditor_id
FROM (
    SELECT @row := @row + 1 as n
    FROM (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t1,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t2,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t3,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t4,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t5,
         (SELECT @row := 0) r
    LIMIT 100000
) numbers;

-- Eliminar tabla temporal
DROP TEMPORARY TABLE IF EXISTS temp_auditors;

-- -----------------------------------------------------------------------------
-- Insertar Keywords para Proyectos (~400,000 keywords)
-- Promedio de 3-5 keywords por proyecto
-- Usa función determinística para evitar duplicados
-- -----------------------------------------------------------------------------
INSERT INTO project_keywords (project_id, keyword)
SELECT DISTINCT
    p.id as project_id,
    CONCAT('keyword', MOD((p.id * 7 + kw.n * 13), 100), '_p', p.id, '_k', kw.n) as keyword
FROM projects p
CROSS JOIN (
    SELECT 1 as n UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5
) kw
WHERE MOD(p.id * 3 + kw.n, 10) < 7  -- 70% de probabilidad de tener keyword (determinístico)
LIMIT 400000;

-- -----------------------------------------------------------------------------
-- Insertar Metadatos de Documentos (~200,000 documentos)
-- Promedio de 2 documentos por proyecto
-- Usa función determinística en lugar de RAND() y UUID()
-- -----------------------------------------------------------------------------
INSERT INTO document_metadata (project_id, tipo, file_id)
SELECT DISTINCT
    p.id as project_id,
    CASE (MOD(p.id * 5 + doc.n * 7, 6))
        WHEN 0 THEN 'PDF'
        WHEN 1 THEN 'DOCX'
        WHEN 2 THEN 'XLSX'
        WHEN 3 THEN 'PPTX'
        WHEN 4 THEN 'TXT'
        ELSE 'IMAGE'
    END as tipo,
    CONCAT('file_', p.id, '_', doc.n, '_', MOD(p.id * 11 + doc.n * 17, 1000000)) as file_id
FROM projects p
CROSS JOIN (
    SELECT 1 as n UNION SELECT 2 UNION SELECT 3
) doc
WHERE MOD(p.id * 3 + doc.n, 10) < 7  -- 70% de probabilidad de tener documento (determinístico)
LIMIT 200000;

-- =============================================================================
-- PARTE 3: Verificación y Estadísticas
-- =============================================================================

-- Mostrar estadísticas de datos insertados
SELECT 'Roles' as tabla, COUNT(*) as cantidad FROM roles
UNION ALL
SELECT 'Usuarios', COUNT(*) FROM users
UNION ALL
SELECT 'Proyectos', COUNT(*) FROM projects
UNION ALL
SELECT 'Keywords', COUNT(*) FROM project_keywords
UNION ALL
SELECT 'Metadatos Documentos', COUNT(*) FROM document_metadata;

-- Verificar índices creados (comentado para evitar output largo, descomentar si necesitas verlo)
-- SHOW INDEX FROM projects;
-- SHOW INDEX FROM users;
-- SHOW INDEX FROM project_keywords;

-- =============================================================================
-- FIN DEL SCRIPT
-- =============================================================================
-- Tiempo estimado de ejecución: 5-15 minutos dependiendo del hardware
-- Espacio en disco requerido: ~500MB - 1GB
-- 
-- Cambios realizados para evitar errores:
-- 1. Keywords: Función determinística para evitar duplicados
-- 2. Auditor_id: Selección determinística en lugar de ORDER BY RAND()
-- 3. Document_metadata: Función determinística en lugar de RAND() y UUID()
-- 4. Todas las funciones aleatorias reemplazadas por funciones determinísticas
-- =============================================================================
