package com.example.gestiondocumental.config;

import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Configuración de métricas personalizadas para pruebas de rendimiento
 */
@Configuration
public class MetricsConfig {

    /**
     * Timer para medir latencia de operaciones de base de datos MySQL
     */
    @Bean
    public Timer mysqlQueryTimer(MeterRegistry registry) {
        return Timer.builder("mysql.query.duration")
                .description("Duración de consultas MySQL")
                .register(registry);
    }

    /**
     * Timer para medir latencia de operaciones de MongoDB
     */
    @Bean
    public Timer mongoQueryTimer(MeterRegistry registry) {
        return Timer.builder("mongo.query.duration")
                .description("Duración de consultas MongoDB")
                .register(registry);
    }

    /**
     * Timer para medir latencia de operaciones combinadas (MySQL + MongoDB)
     */
    @Bean
    public Timer combinedQueryTimer(MeterRegistry registry) {
        return Timer.builder("combined.query.duration")
                .description("Duración de operaciones combinadas MySQL+MongoDB")
                .register(registry);
    }
}
