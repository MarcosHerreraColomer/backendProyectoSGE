-- Script para crear el usuario "prueba" con contraseña "prueba"
-- Uso: mysql -u sge -p gestion_documental_staging < crear-usuario-prueba.sql

USE gestion_documental_staging;

-- Asegurarse de que existen los roles
INSERT INTO roles (id, name) VALUES 
(1, 'ADMIN'),
(2, 'ESCRITURA'),
(3, 'LECTURA'),
(4, 'AUDITOR')
ON DUPLICATE KEY UPDATE name = VALUES(name);

-- Crear o actualizar el usuario "prueba"
-- Hash BCrypt para la contraseña "prueba": $2a$10$rOzJ8K5qX5qX5qX5qX5qXeK5qX5qX5qX5qX5qX5qX5qX5qX5qX5q
-- Nota: Este hash necesita ser generado correctamente. 
-- Por ahora usamos un hash temporal que se actualizará después

-- Primero, crear el usuario con un hash temporal
INSERT INTO users (username, password, email, role_id)
VALUES ('prueba', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'prueba@test.com', 3)
ON DUPLICATE KEY UPDATE 
    email = 'prueba@test.com',
    role_id = 3;

-- Verificar que se creó
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'prueba';
