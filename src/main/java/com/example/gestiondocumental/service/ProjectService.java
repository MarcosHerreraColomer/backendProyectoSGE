package com.example.gestiondocumental.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.mongodb.gridfs.GridFsResource;
import org.springframework.data.mongodb.gridfs.GridFsTemplate;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.data.mongodb.core.query.Criteria;
import com.mongodb.client.gridfs.model.GridFSFile;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;
import com.example.gestiondocumental.entity.AuditLog;
import com.example.gestiondocumental.entity.DocumentMetadataEntity;
import com.example.gestiondocumental.entity.ProjectEntity;
import com.example.gestiondocumental.entity.UserEntity;
import com.example.gestiondocumental.repository.AuditRepository;
import com.example.gestiondocumental.repository.DocumentMetadataRepository;
import com.example.gestiondocumental.repository.ProjectRepository;
import com.example.gestiondocumental.repository.UserRepository;
import org.bson.types.ObjectId;
import java.io.InputStream;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Service
public class ProjectService {

    private static final Logger logger = LoggerFactory.getLogger(ProjectService.class);

    @Autowired
    private ProjectRepository projectRepository;

    @Autowired
    private DocumentMetadataRepository documentMetadataRepository;

    @Autowired
    private GridFsTemplate gridFsTemplate;

    @Autowired
    private AuditRepository auditRepository;

    @Autowired
    private UserRepository userRepository;

    @Transactional
    public ProjectEntity createProject(ProjectEntity project, MultipartFile[] files) {
        if (project.getTipo() == null) {
            project.setTipo(ProjectEntity.TipoProyecto.IT);
        }
        if (project.getKeywords() == null) {
            project.setKeywords(new java.util.HashSet<>());
        }
        ProjectEntity savedProject = projectRepository.save(project);
        if (files != null) {
            for (MultipartFile file : files) {
                try {
                    ObjectId fileId = gridFsTemplate.store(file.getInputStream(), file.getOriginalFilename(), file.getContentType());
                    DocumentMetadataEntity metadata = new DocumentMetadataEntity();
                    metadata.setProject(savedProject);
                    metadata.setTipo(file.getOriginalFilename());
                    metadata.setFileId(fileId.toString());
                    documentMetadataRepository.save(metadata);
                } catch (Exception e) {
                    throw new RuntimeException("Error al almacenar archivo: " + e.getMessage());
                }
            }
        }
        logAudit("CREATE", "Proyecto creado con ID: " + savedProject.getId());
        return savedProject;
    }

    public List<ProjectEntity> getAllProjects() {
        return projectRepository.findAll();
    }

    public ProjectEntity getProjectById(Long id) {
        Optional<ProjectEntity> project = projectRepository.findById(id);
        return project.orElseThrow(() -> new RuntimeException("Proyecto no encontrado"));
    }
public ProjectEntity updateProject(Long id, ProjectEntity projectDetails) {
    ProjectEntity project = getProjectById(id);
    project.setNombre(projectDetails.getNombre());
    project.setFechaInicio(projectDetails.getFechaInicio());
    project.setFechaFin(projectDetails.getFechaFin());
    project.setCodigo(projectDetails.getCodigo());
    project.setTipo(projectDetails.getTipo());
    project.setActivo(projectDetails.getActivo());
    project.setCalificacion(projectDetails.getCalificacion());
    project.setBajadaCalificacion(projectDetails.getBajadaCalificacion());
    project.setAuditor(projectDetails.getAuditor());
    project.setEnCooperacion(projectDetails.getEnCooperacion());
    project.setFases(projectDetails.getFases());
    project.setKeywords(projectDetails.getKeywords());  // Cambiado a keywords
    ProjectEntity updatedProject = projectRepository.save(project);
    logAudit("UPDATE", "Proyecto actualizado con ID: " + id);
    return updatedProject;
}

    public void deleteProject(Long id) {
        projectRepository.deleteById(id);
        logAudit("DELETE", "Proyecto eliminado con ID: " + id);
    }

    public List<ProjectEntity> search(String keyword) {
        return projectRepository.searchByKeyword(keyword);
    }

    public Map<String, Long> getStats() {
        long totalProjects = projectRepository.count();
        long activos = projectRepository.countByActivo(true);
        Map<String, Long> stats = new HashMap<>();
        stats.put("totalProjects", totalProjects);
        stats.put("activos", activos);
        // Stats por tipo
        stats.put("projectsIT", projectRepository.countByTipo(ProjectEntity.TipoProyecto.IT));
        stats.put("projectsID", projectRepository.countByTipo(ProjectEntity.TipoProyecto.I_D));
        stats.put("projectsITID", projectRepository.countByTipo(ProjectEntity.TipoProyecto.IT_I_D));
        // Stats por calificación
        stats.put("calificacionBaja", projectRepository.countByCalificacion(ProjectEntity.Calificacion.BAJA));
        stats.put("calificacionMedia", projectRepository.countByCalificacion(ProjectEntity.Calificacion.MEDIA));
        stats.put("calificacionAlta", projectRepository.countByCalificacion(ProjectEntity.Calificacion.ALTA));
        // Opcional: Más stats, e.g., por cooperación
        stats.put("enCooperacion", projectRepository.countByEnCooperacion(true));
        return stats;
    }

    public List<DocumentMetadataEntity> getProjectDocuments(Long projectId) {
        return documentMetadataRepository.findByProjectId(projectId);
    }

    @Transactional
    public void uploadDocumentsToProject(Long projectId, MultipartFile[] files) {
        ProjectEntity project = getProjectById(projectId);
        if (files != null) {
            for (MultipartFile file : files) {
                try {
                    ObjectId fileId = gridFsTemplate.store(file.getInputStream(), file.getOriginalFilename(), file.getContentType());
                    DocumentMetadataEntity metadata = new DocumentMetadataEntity();
                    metadata.setProject(project);
                    metadata.setTipo(file.getOriginalFilename());
                    metadata.setFileId(fileId.toString());
                    documentMetadataRepository.save(metadata);
                } catch (Exception e) {
                    throw new RuntimeException("Error al almacenar archivo: " + e.getMessage());
                }
            }
        }
        logAudit("UPLOAD", "Documentos subidos al proyecto con ID: " + projectId);
    }

    public InputStream downloadFile(String fileId) {
        try {
            Query query = new Query(Criteria.where("_id").is(new ObjectId(fileId)));
            GridFSFile file = gridFsTemplate.find(query).first();
            if (file == null) {
                throw new RuntimeException("Archivo no encontrado con ID: " + fileId);
            }
            GridFsResource resource = gridFsTemplate.getResource(file);
            if (resource != null && resource.exists()) {
                return resource.getInputStream();
            } else {
                throw new RuntimeException("Archivo no encontrado con ID: " + fileId);
            }
        } catch (Exception e) {
            throw new RuntimeException("Error al descargar archivo: " + e.getMessage());
        }
    }

    public String getFileName(String fileId) {
        try {
            Query query = new Query(Criteria.where("_id").is(new ObjectId(fileId)));
            GridFSFile file = gridFsTemplate.find(query).first();
            if (file == null) {
                throw new RuntimeException("Archivo no encontrado con ID: " + fileId);
            }
            return file.getFilename();
        } catch (Exception e) {
            throw new RuntimeException("Error al obtener nombre del archivo: " + e.getMessage());
        }
    }

    private void logAudit(String action, String details) {
        String username = SecurityContextHolder.getContext().getAuthentication().getName();
        UserEntity user = userRepository.findByUsername(username);
        Long userId = (user != null) ? user.getId() : 0L;
        AuditLog auditLog = new AuditLog();
        auditLog.setAction(action);
        auditLog.setUserId(userId);
        auditLog.setDetails(details);
        auditRepository.save(auditLog);

        // Log en TXT
        logger.info("[AUDIT] Action: {}, User: {}, Details: {}", action, username, details);
    }
}