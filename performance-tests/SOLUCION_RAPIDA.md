# 🚀 Solución Rápida: Actualizar Hash de Usuario Existente

## Problema

Todos los usuarios en la base de datos tienen hashes de contraseña con formato incorrecto (sin el prefijo `$2a$` que Spring Security requiere).

## Solución

**NO necesitas crear nuevos usuarios.** Solo actualiza el hash del usuario existente `integrationuser` usando Spring Boot para generar el hash correcto.

---

## 📋 Pasos

### Paso 1: Asegúrate de que Spring Boot está corriendo

```powershell
.\iniciar-staging.ps1
```

**IMPORTANTE:** Si acabas de agregar el endpoint `/api/auth/hash-password`, necesitas reiniciar Spring Boot para que esté disponible.

### Paso 2: Actualizar el hash del usuario `integrationuser`

```powershell
.\actualizar-hash-usuario.ps1 -Username "integrationuser" -Password "password"
```

Este script:
1. ✅ Genera el hash BCrypt correcto usando Spring Boot
2. ✅ Verifica que el usuario existe
3. ✅ Actualiza el hash en la base de datos
4. ✅ Verifica que el login funciona

### Paso 3: Ejecutar las pruebas

```powershell
.\ejecutar-k6.ps1 -TestScript "k6-smoke-test.js"
```

---

## 🔧 Para otros usuarios

Si necesitas actualizar otro usuario existente:

```powershell
.\actualizar-hash-usuario.ps1 -Username "nombre_usuario" -Password "contraseña"
```

---

## ✅ Verificación

Después de actualizar, verifica que funciona:

```powershell
.\verificar-login.ps1 -Username "integrationuser" -Password "password"
```

Deberías ver:
```
OK: Login exitoso
OK: Token recibido
```

---

## 📝 Notas

- El script **NO crea nuevos usuarios**, solo actualiza los existentes
- El hash se genera usando Spring Boot, así que siempre será compatible
- No necesitas conocer el formato del hash, Spring Boot lo genera correctamente
- El usuario debe existir en la base de datos antes de ejecutar el script

---

## 🆘 Si algo falla

1. **Verifica que Spring Boot está corriendo:**
   ```powershell
   Invoke-WebRequest -Uri "http://localhost:8080/health"
   ```

2. **Verifica que el endpoint de hash está disponible:**
   ```powershell
   $body = @{password="test"} | ConvertTo-Json
   Invoke-WebRequest -Uri "http://localhost:8080/api/auth/hash-password" -Method POST -Body $body -Headers @{"Content-Type"="application/json"}
   ```

3. **Verifica que el usuario existe:**
   ```powershell
   mysql -u sge -p gestion_documental_staging
   SELECT username FROM users WHERE username = 'integrationuser';
   ```

---

**Última actualización:** Febrero 2026
