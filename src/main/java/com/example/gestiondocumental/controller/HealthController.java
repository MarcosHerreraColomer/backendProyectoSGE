package com.example.gestiondocumental.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import java.util.HashMap;
import java.util.Map;

@RestController
@RequestMapping("/health")
public class HealthController {

    @GetMapping
    public ResponseEntity<Map<String, Object>> getHealth() {
        Map<String, Object> response = new HashMap<>();
        response.put("status", "UP");
        response.put("message", "La aplicación está corriendo correctamente.");

        // Lista de APIs disponibles (expande según necesites)
        Map<String, String> apis = new HashMap<>();
        apis.put("/api/auth/login", "POST - Autenticación de usuarios (público)");
        apis.put("/api/projects", "GET - Lista de proyectos, POST - Crear proyecto (auth requerido)");
        apis.put("/api/projects/{id}", "GET - Detalle de proyecto, PUT - Actualizar, DELETE - Eliminar (auth requerido)");
        apis.put("/api/projects/search", "GET - Búsqueda por palabra clave (auth requerido)");
        apis.put("/api/projects/stats", "GET - Estadísticas para informes/gráficas (auth requerido)");
        apis.put("/api/projects/documents/{fileId}", "GET - Descargar documento (auth requerido)");
        apis.put("/api/admin/users", "GET - Lista de usuarios, POST - Crear, etc. (solo admin)");
        apis.put("/actuator/health", "GET - Health check detallado de Actuator (público)");
        apis.put("/health", "GET - Este endpoint de status y APIs (público)");

        response.put("apisDisponibles", apis);

        return ResponseEntity.ok(response);
    }
}