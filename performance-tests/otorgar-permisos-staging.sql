-- Script para otorgar permisos al usuario 'sge' en la base de datos de staging
-- Ejecutar como administrador MySQL (root)
-- Uso: Get-Content performance-tests/otorgar-permisos-staging.sql | mysql -u root -p

-- Otorgar todos los permisos al usuario sge en la base de datos gestion_documental_staging
GRANT ALL PRIVILEGES ON gestion_documental_staging.* TO 'sge'@'localhost';

-- Aplicar los cambios
FLUSH PRIVILEGES;

-- Verificar permisos
SHOW GRANTS FOR 'sge'@'localhost';
