USE gestion_documental_staging;
UPDATE users SET password = '$2a$10$tCjj2hV.fz8ILBRrVEBmi.OVmAmwNnQs55D15GI7fT4652.kX8Iw2' WHERE username = 'integrationuser';
SELECT id, username, email, LEFT(password, 20) as password_preview FROM users WHERE username = 'integrationuser';
