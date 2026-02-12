package com.example.gestiondocumental.controller;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import com.example.gestiondocumental.entity.DocumentMetadataEntity;
import com.example.gestiondocumental.entity.ProjectEntity;
import com.example.gestiondocumental.service.ProjectService;
import java.io.InputStream;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/projects")
public class ProjectController {

    @Autowired
    private ProjectService projectService;

    /** Crear proyecto con JSON (sin archivos). Evita multipart y posibles 403 por CORS/preflight. */
    @PostMapping(consumes = { MediaType.APPLICATION_JSON_VALUE })
    @PreAuthorize("hasAnyRole('ADMIN', 'ESCRITURA')")
    public ProjectEntity createProjectJson(@RequestBody ProjectEntity project) {
        return projectService.createProject(project, null);
    }

    @PostMapping(consumes = { MediaType.MULTIPART_FORM_DATA_VALUE })
    @PreAuthorize("hasAnyRole('ADMIN', 'ESCRITURA')")
    public ProjectEntity createProject(@RequestPart("project") ProjectEntity project, @RequestPart(value = "files", required = false) MultipartFile[] files) {
        return projectService.createProject(project, files);
    }

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'LECTURA', 'ESCRITURA', 'AUDITOR')")
    public List<ProjectEntity> getAllProjects() {
        return projectService.getAllProjects();
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAnyRole('ADMIN', 'LECTURA', 'ESCRITURA', 'AUDITOR')")
    public ProjectEntity getProjectById(@PathVariable Long id) {
        return projectService.getProjectById(id);
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAnyRole('ADMIN', 'ESCRITURA')")
    public ProjectEntity updateProject(@PathVariable Long id, @RequestBody ProjectEntity project) {
        return projectService.updateProject(id, project);
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAnyRole('ADMIN', 'ESCRITURA')")
    public void deleteProject(@PathVariable Long id) {
        projectService.deleteProject(id);
    }

    @GetMapping("/search")
    @PreAuthorize("hasAnyRole('ADMIN', 'LECTURA', 'ESCRITURA', 'AUDITOR')")
    public List<ProjectEntity> searchProjects(@RequestParam String keyword) {
        return projectService.search(keyword);
    }

    @GetMapping("/stats")
    @PreAuthorize("hasAnyRole('ADMIN', 'AUDITOR')")
    public Map<String, Long> getStats() {
        return projectService.getStats();
    }

    @GetMapping("/{id}/documents")
    @PreAuthorize("hasAnyRole('ADMIN', 'LECTURA', 'ESCRITURA', 'AUDITOR')")
    public List<DocumentMetadataEntity> getProjectDocuments(@PathVariable Long id) {
        return projectService.getProjectDocuments(id);
    }

    @PostMapping(value = "/{id}/documents", consumes = { MediaType.MULTIPART_FORM_DATA_VALUE })
    @PreAuthorize("hasAnyRole('ADMIN', 'ESCRITURA')")
    public void uploadDocumentsToProject(@PathVariable Long id, @RequestPart(value = "files", required = false) MultipartFile[] files) {
        projectService.uploadDocumentsToProject(id, files);
    }

    @GetMapping("/documents/{fileId}/download")
    @PreAuthorize("hasAnyRole('ADMIN', 'LECTURA', 'ESCRITURA', 'AUDITOR')")
    public ResponseEntity<org.springframework.core.io.InputStreamResource> downloadDocument(@PathVariable String fileId) throws Exception {
        InputStream inputStream = projectService.downloadFile(fileId);
        String fileName = projectService.getFileName(fileId);
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + fileName + "\"")
                .contentType(MediaType.APPLICATION_OCTET_STREAM)
                .body(new org.springframework.core.io.InputStreamResource(inputStream));
    }
}