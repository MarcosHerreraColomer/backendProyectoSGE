package com.example.gestiondocumental.entity;

import jakarta.persistence.*;
import lombok.Data;

@Entity
@Table(name = "document_metadata")
@Data
public class DocumentMetadataEntity {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne
    @JoinColumn(name = "project_id")
    private ProjectEntity project;

    private String tipo;
    private String fileId;  // GridFS ID
}