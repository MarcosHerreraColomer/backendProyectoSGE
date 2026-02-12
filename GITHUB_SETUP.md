# Instrucciones para Subir el Proyecto a GitHub

## Paso 1: Instalar Git (si no está instalado)

1. Descarga Git desde: https://git-scm.com/download/win
2. Instala Git siguiendo el asistente de instalación
3. Reinicia tu terminal/PowerShell

## Paso 2: Configurar Git (primera vez)

```bash
git config --global user.name "Tu Nombre"
git config --global user.email "tu.email@ejemplo.com"
```

## Paso 3: Inicializar el Repositorio Git

Abre PowerShell o Git Bash en la carpeta del proyecto y ejecuta:

```bash
cd "c:\Users\PC\Proyecto SGE final\backend"
git init
```

## Paso 4: Agregar Archivos al Repositorio

```bash
git add .
git commit -m "Initial commit: Sistema de Gestión Documental Backend"
```

## Paso 5: Crear Repositorio en GitHub

1. Ve a https://github.com
2. Inicia sesión en tu cuenta
3. Haz clic en el botón "+" (arriba a la derecha) y selecciona "New repository"
4. Nombre del repositorio: `gestion-documental-backend` (o el que prefieras)
5. Descripción: "Backend Spring Boot para Sistema de Gestión Documental"
6. Elige si será público o privado
7. **NO** marques "Initialize this repository with a README" (ya tenemos uno)
8. Haz clic en "Create repository"

## Paso 6: Conectar con GitHub y Subir

GitHub te mostrará comandos. Ejecuta estos (reemplaza `TU_USUARIO` y `TU_REPOSITORIO`):

```bash
git remote add origin https://github.com/TU_USUARIO/TU_REPOSITORIO.git
git branch -M main
git push -u origin main
```

Si GitHub te pide autenticación:
- Usa un Personal Access Token (no tu contraseña)
- Para crear uno: GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token
- Permisos necesarios: `repo`

## Comandos Útiles para el Futuro

### Ver el estado del repositorio
```bash
git status
```

### Agregar cambios
```bash
git add .
git commit -m "Descripción de los cambios"
git push
```

### Ver el historial de commits
```bash
git log
```

## Notas Importantes

- El archivo `application.properties` está en `.gitignore` para proteger tus credenciales
- Usa `application.properties.example` como plantilla
- Los archivos compilados (`target/`) y logs están excluidos del repositorio
- Nunca subas credenciales reales a GitHub
