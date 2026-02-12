-- =============================================================================
-- Migración: palabras clave libres (quien crea el proyecto las define).
-- Base de datos: MySQL. Ejecutar sobre la base gestion_documental.
-- =============================================================================

-- Si la columna keyword es ENUM (como en tu DER), con esto basta:
ALTER TABLE project_keywords
  MODIFY COLUMN keyword VARCHAR(255) NOT NULL;

-- -----------------------------------------------------------------------------
-- Si al ejecutar lo anterior MySQL devuelve error por un CHECK constraint,
-- ejecuta antes esta línea (y sustituye "project_keywords_chk_1" por el nombre
-- que salga en: SHOW CREATE TABLE project_keywords;):
--
--   ALTER TABLE project_keywords DROP CHECK project_keywords_chk_1;
--
-- Luego vuelve a ejecutar el MODIFY COLUMN de arriba.
-- =============================================================================
