package com.example.gestiondocumental.repository;

import com.example.gestiondocumental.entity.ProjectEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import java.util.List;

public interface ProjectRepository extends JpaRepository<ProjectEntity, Long> {
    @Query(value = "SELECT * FROM projects p WHERE p.nombre LIKE CONCAT('%', ?1, '%') OR p.codigo LIKE CONCAT('%', ?1, '%') OR EXISTS (SELECT 1 FROM project_keywords pk WHERE pk.project_id = p.id AND pk.keyword LIKE CONCAT('%', ?1, '%'))", nativeQuery = true)
    List<ProjectEntity> searchByKeyword(String keyword);

    long countByActivo(boolean activo);

    long countByTipo(ProjectEntity.TipoProyecto tipo);

    long countByCalificacion(ProjectEntity.Calificacion calificacion);

    long countByEnCooperacion(boolean enCooperacion);
}