-- Script para verificar el usuario integrationuser con el hash exacto que proporcionaste
-- Uso: mysql -u sge -p gestion_documental_staging < verificar-usuario-exacto.sql

USE gestion_documental_staging;

-- Verificar si el usuario existe y mostrar su información completa
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id,
    u.password as password_hash_completo,
    LEFT(u.password, 10) as password_prefijo,
    LENGTH(u.password) as password_length,
    CASE 
        WHEN u.password LIKE '$10$%' THEN 'Hash sin prefijo $2a$'
        WHEN u.password LIKE '$2a$10$%' THEN 'Hash con prefijo $2a$'
        WHEN u.password LIKE '$2b$10$%' THEN 'Hash con prefijo $2b$'
        ELSE 'Formato desconocido'
    END as formato_hash
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'integrationuser';

-- Si no existe, mostrar todos los usuarios para referencia
SELECT 'Total de usuarios en la base de datos:' as info, COUNT(*) as total FROM users;

-- Mostrar algunos usuarios de ejemplo
SELECT 'Ejemplos de usuarios:' as info;
SELECT username, email, role_id FROM users LIMIT 5;
