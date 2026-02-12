-- Script para verificar que el usuario integrationuser existe y tiene los datos correctos
-- Uso: mysql -u sge -p gestion_documental_staging < verificar-usuario.sql

USE gestion_documental_staging;

-- Verificar que el usuario existe
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id,
    CASE 
        WHEN u.password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy' 
        THEN 'Password hash correcto (password)' 
        ELSE 'Password hash diferente' 
    END as password_status
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'integrationuser';

-- Si no existe, mostrar todos los usuarios para referencia
SELECT COUNT(*) as total_usuarios FROM users;

-- Mostrar algunos usuarios de ejemplo
SELECT username, email, role_id FROM users LIMIT 5;
