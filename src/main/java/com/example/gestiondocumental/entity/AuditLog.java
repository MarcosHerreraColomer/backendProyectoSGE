package com.example.gestiondocumental.entity;

import lombok.Data;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;
import java.time.LocalDateTime;

@Document(collection = "audits")
@Data
public class AuditLog {
    @Id
    private String id;
    private String action;
    private Long userId;
    private LocalDateTime timestamp = LocalDateTime.now();
    private String details;
}