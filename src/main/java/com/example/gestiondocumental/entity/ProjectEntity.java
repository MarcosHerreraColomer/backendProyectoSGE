package com.example.gestiondocumental.entity;

import jakarta.persistence.*;
import lombok.Data;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.Set;

@Entity
@Table(name = "projects")
@Data
public class ProjectEntity {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String nombre;
    @Column(columnDefinition = "DATETIME DEFAULT CURRENT_TIMESTAMP")
    private LocalDateTime fechaCreacion;
    private LocalDate fechaInicio;
    private LocalDate fechaFin;
    @Column(unique = true)
    private String codigo;
    @Enumerated(EnumType.STRING)
    private TipoProyecto tipo;
    private Boolean activo = true;
    @Enumerated(EnumType.STRING)
    private Calificacion calificacion;
    private Boolean bajadaCalificacion = false;
    @ManyToOne
    @JoinColumn(name = "auditor_id")
    private UserEntity auditor;
    private Boolean enCooperacion = false;
    private Integer fases = 0;

    /** Palabras clave libres definidas por quien crea/edita el proyecto. */
    @ElementCollection
    @CollectionTable(name = "project_keywords", joinColumns = @JoinColumn(name = "project_id"))
    @Column(name = "keyword", length = 255)
    private Set<String> keywords = new HashSet<>();

    public enum TipoProyecto { IT, I_D, IT_I_D }
    public enum Calificacion { BAJA, MEDIA, ALTA }
}