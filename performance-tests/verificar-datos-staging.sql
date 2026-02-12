-- Script para verificar que los datos de staging están correctos
USE gestion_documental_staging;

-- Verificar conteos
SELECT 'Roles' as tabla, COUNT(*) as cantidad FROM roles
UNION ALL
SELECT 'Usuarios', COUNT(*) FROM users
UNION ALL
SELECT 'Proyectos', COUNT(*) FROM projects
UNION ALL
SELECT 'Keywords', COUNT(*) FROM project_keywords
UNION ALL
SELECT 'Metadatos Documentos', COUNT(*) FROM document_metadata;

-- Verificar usuario de pruebas
SELECT 'Usuario de pruebas' as tipo, username, email, r.name as rol 
FROM users u 
JOIN roles r ON u.role_id = r.id 
WHERE username = 'integrationuser';

-- Verificar algunos proyectos de ejemplo
SELECT 'Ejemplos de proyectos' as tipo, id, nombre, codigo, tipo, activo 
FROM projects 
LIMIT 5;

-- Verificar distribución de roles
SELECT r.name as rol, COUNT(*) as cantidad_usuarios
FROM users u
JOIN roles r ON u.role_id = r.id
GROUP BY r.name;

-- Verificar proyectos con auditores asignados
SELECT COUNT(*) as proyectos_con_auditor
FROM projects
WHERE auditor_id IS NOT NULL;
