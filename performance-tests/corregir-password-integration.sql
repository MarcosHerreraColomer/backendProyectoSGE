-- Script para corregir el password del usuario integrationuser
-- El hash debe tener el prefijo $2a$ para que Spring Security lo reconozca correctamente
-- Uso: mysql -u sge -p gestion_documental_staging < corregir-password-integration.sql

USE gestion_documental_staging;

-- Ver estado actual del usuario
SELECT 'ESTADO ACTUAL:' as estado;
SELECT 
    id,
    username,
    LEFT(password, 10) as password_prefijo,
    LENGTH(password) as password_length,
    email,
    role_id
FROM users 
WHERE username = 'integrationuser';

-- Actualizar con el hash correcto (con prefijo $2a$)
-- Hash completo para la contraseña "password"
UPDATE users 
SET password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy'
WHERE username = 'integrationuser';

-- Verificar que se actualizó correctamente
SELECT 'ESTADO DESPUES DE ACTUALIZAR:' as estado;
SELECT 
    id,
    username,
    LEFT(password, 10) as password_prefijo,
    LENGTH(password) as password_length,
    CASE 
        WHEN password = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy' 
        THEN 'Password correcto (tiene prefijo $2a$)' 
        ELSE 'Password incorrecto' 
    END as password_status,
    email,
    role_id
FROM users 
WHERE username = 'integrationuser';
