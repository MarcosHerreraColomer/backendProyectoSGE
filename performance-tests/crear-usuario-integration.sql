-- Script SQL para crear o actualizar el usuario integrationuser
-- Uso: mysql -u sge -p gestion_documental_staging < crear-usuario-integration.sql

USE gestion_documental_staging;

-- Verificar si el usuario existe (antes)
SELECT 'ANTES - Estado del usuario:' as estado;
SELECT id, username, email, role_id FROM users WHERE username = 'integrationuser';

-- Asegurarse de que existe el rol LECTURA (role_id = 3)
-- Nota: Si los roles ya existen, esto no hará nada
INSERT INTO roles (id, name) VALUES 
(1, 'ADMIN'),
(2, 'ESCRITURA'),
(3, 'LECTURA'),
(4, 'AUDITOR')
ON DUPLICATE KEY UPDATE name = VALUES(name);

-- Crear o actualizar el usuario integrationuser
-- Password hash para "password": $2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy
INSERT INTO users (username, password, email, role_id)
VALUES ('integrationuser', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'integration@test.com', 3)
ON DUPLICATE KEY UPDATE 
    password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy',
    email = 'integration@test.com',
    role_id = 3;

-- Verificar que se creó/actualizó correctamente (después)
SELECT 'DESPUES - Estado del usuario:' as estado;
SELECT 
    u.id,
    u.username,
    u.email,
    r.name as role_name,
    u.role_id,
    CASE 
        WHEN u.password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy' 
        THEN 'Password correcto (password)' 
        ELSE 'Password incorrecto' 
    END as password_status
FROM users u
LEFT JOIN roles r ON u.role_id = r.id
WHERE u.username = 'integrationuser';
