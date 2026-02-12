package com.example.gestiondocumental.repository;

import com.example.gestiondocumental.entity.DocumentMetadataEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface DocumentMetadataRepository extends JpaRepository<DocumentMetadataEntity, Long> {
    List<DocumentMetadataEntity> findByProjectId(Long projectId);
}