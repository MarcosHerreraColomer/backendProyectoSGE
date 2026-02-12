-- Script SQL para generar dataset realista de pruebas de rendimiento
-- Objetivo: Crear 50k-500k filas en tablas principales para pruebas realistas
-- Uso: mysql -u usuario -p gestion_documental_staging < generate-test-data.sql

-- Limpiar datos existentes (opcional, comentar si quieres mantener datos)
-- TRUNCATE TABLE projects;
-- TRUNCATE TABLE users;
-- TRUNCATE TABLE project_keywords;

-- Insertar roles si no existen
INSERT IGNORE INTO roles (name) VALUES ('ADMIN'), ('ESCRITURA'), ('LECTURA'), ('AUDITOR');

-- Insertar usuarios de prueba (100 usuarios)
INSERT INTO users (username, password, email, role_id)
SELECT 
    CONCAT('user', n) as username,
    '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy' as password, -- password: "password"
    CONCAT('user', n, '@test.com') as email,
    CASE 
        WHEN n % 10 = 0 THEN 1  -- 10% ADMIN
        WHEN n % 10 IN (1,2) THEN 2  -- 20% ESCRITURA
        WHEN n % 10 IN (3,4,5,6,7) THEN 3  -- 50% LECTURA
        ELSE 4  -- 20% AUDITOR
    END as role_id
FROM (
    SELECT @row := @row + 1 as n
    FROM (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t1,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t2,
         (SELECT 0 UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) t3,
         (SELECT @row := 0) r
    LIMIT 100
) numbers;

-- Insertar proyectos (100,000 proyectos para pruebas de rendimiento)
-- Ajusta el número según tus necesidades (50k-500k)
INSERT INTO projects (nombre, codigo, tipo, activo, fecha_creacion, fecha_inicio, fecha_fin, calificacion, en_cooperacion, fases, auditor_id)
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
    DATE_SUB(NOW(), INTERVAL FLOOR(RAND() * 365) DAY) as fecha_creacion,
    DATE_SUB(NOW(), INTERVAL FLOOR(RAND() * 180) DAY) as fecha_inicio,
    DATE_ADD(NOW(), INTERVAL FLOOR(RAND() * 365) DAY) as fecha_fin,
    CASE (n % 3)
        WHEN 0 THEN 'BAJA'
        WHEN 1 THEN 'MEDIA'
        ELSE 'ALTA'
    END as calificacion,
    CASE (n % 5)
        WHEN 0 THEN TRUE  -- 20% en cooperación
        ELSE FALSE
    END as en_cooperacion,
    FLOOR(RAND() * 5) as fases,
    CASE (n % 10)
        WHEN 0 THEN (SELECT id FROM users WHERE role_id = 4 LIMIT 1)  -- 10% con auditor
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

-- Insertar keywords para proyectos (promedio 3-5 keywords por proyecto)
-- Esto crea aproximadamente 400k filas en project_keywords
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

-- Crear índices si no existen (importante para rendimiento)
-- Estos índices deberían estar en las migraciones, pero los incluimos por si acaso
CREATE INDEX IF NOT EXISTS idx_projects_activo ON projects(activo);
CREATE INDEX IF NOT EXISTS idx_projects_tipo ON projects(tipo);
CREATE INDEX IF NOT EXISTS idx_projects_calificacion ON projects(calificacion);
CREATE INDEX IF NOT EXISTS idx_projects_fecha_creacion ON projects(fecha_creacion);
CREATE INDEX IF NOT EXISTS idx_project_keywords_keyword ON project_keywords(keyword);

-- Usuario específico para pruebas de carga
INSERT INTO users (username, password, email, role_id)
VALUES ('integrationuser', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'integration@test.com', 3)
ON DUPLICATE KEY UPDATE username = username;

-- Estadísticas finales
SELECT 'Usuarios creados:' as tipo, COUNT(*) as cantidad FROM users
UNION ALL
SELECT 'Proyectos creados:', COUNT(*) FROM projects
UNION ALL
SELECT 'Keywords creadas:', COUNT(*) FROM project_keywords;
