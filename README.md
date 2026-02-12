# Sistema de Gestión Documental - Backend

Backend desarrollado con Spring Boot para la plataforma de gestión documental.

## Tecnologías

- **Java 17**
- **Spring Boot 3.2.0**
- **Spring Security** (JWT Authentication)
- **Spring Data JPA** (MySQL)
- **Spring Data MongoDB** (GridFS para documentos)
- **Maven**

## Requisitos Previos

- Java 17 o superior
- Maven 3.6+
- MySQL 8.0+
- MongoDB 4.4+

## Configuración

1. Clona el repositorio:
```bash
git clone <url-del-repositorio>
cd backend
```

2. Copia el archivo de configuración de ejemplo:
```bash
cp src/main/resources/application.properties.example src/main/resources/application.properties
```

3. Edita `src/main/resources/application.properties` con tus credenciales:
   - Configura la conexión a MySQL
   - Configura la conexión a MongoDB
   - Establece una clave secreta JWT segura (mínimo 32 caracteres)

4. Crea las bases de datos:
   - MySQL: `gestion_documental`
   - MongoDB: `gestion_documental`

## Ejecución

### Desarrollo
```bash
mvn spring-boot:run
```

### Compilación
```bash
mvn clean package
```

### Ejecutar JAR compilado
```bash
java -jar target/gestion-documental-0.0.1-SNAPSHOT.jar
```

## Estructura del Proyecto

```
src/
├── main/
│   ├── java/com/example/gestiondocumental/
│   │   ├── config/          # Configuraciones (Security, CORS)
│   │   ├── controller/       # Controladores REST
│   │   ├── dto/             # Data Transfer Objects
│   │   ├── entity/          # Entidades JPA/MongoDB
│   │   ├── repository/      # Repositorios Spring Data
│   │   ├── security/        # Filtros y servicios de seguridad
│   │   └── service/         # Lógica de negocio
│   └── resources/
│       ├── db/migration/    # Migraciones Flyway
│       └── application.properties
└── test/                    # Tests unitarios e integración
```

## Endpoints Principales

- `POST /api/auth/login` - Autenticación de usuarios
- `GET /api/health` - Health check
- `GET /api/projects` - Listar proyectos (requiere autenticación)
- `GET /api/users` - Gestión de usuarios (requiere rol ADMIN)

## Seguridad

- Autenticación basada en JWT
- Roles: ADMIN, USER
- CORS configurado
- Auditoría de acciones en MongoDB

## Testing

```bash
mvn test
```

## Licencia

[Especificar licencia]
