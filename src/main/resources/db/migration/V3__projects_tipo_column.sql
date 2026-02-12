-- tipo debe ser ENUM de 3 valores: IT, I+D (I_D), IT+I+D (IT_I_D)
-- En Java el enum es TipoProyecto { IT, I_D, IT_I_D }; en BD se guardan así.
ALTER TABLE projects MODIFY COLUMN tipo ENUM('IT', 'I_D', 'IT_I_D') NOT NULL;
