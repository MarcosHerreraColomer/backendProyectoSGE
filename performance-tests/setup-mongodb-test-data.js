// Script MongoDB para generar datos de prueba
// Objetivo: Crear documentos representativos en MongoDB para pruebas de rendimiento
// Uso: mongo gestion_documental_staging setup-mongodb-test-data.js

// Conectar a la base de datos
db = db.getSiblingDB('gestion_documental_staging');

print('Generando datos de prueba para MongoDB...');

// Limpiar colecciones existentes (opcional)
// db.audit_logs.drop();
// db.document_metadata.drop();

// Crear índices para optimizar consultas
db.audit_logs.createIndex({ timestamp: 1 });
db.audit_logs.createIndex({ action: 1 });
db.audit_logs.createIndex({ username: 1 });
db.document_metadata.createIndex({ project_id: 1 });
db.document_metadata.createIndex({ tipo: 1 });
db.document_metadata.createIndex({ fileId: 1 });

// Generar logs de auditoría (10,000 documentos)
print('Generando logs de auditoría...');
const actions = ['CREATE', 'UPDATE', 'DELETE', 'READ', 'DOWNLOAD', 'UPLOAD'];
const usernames = [];
for (let i = 1; i <= 100; i++) {
    usernames.push(`user${i}`);
}

const auditLogs = [];
for (let i = 0; i < 10000; i++) {
    const timestamp = new Date(Date.now() - Math.random() * 365 * 24 * 60 * 60 * 1000);
    auditLogs.push({
        action: actions[Math.floor(Math.random() * actions.length)],
        username: usernames[Math.floor(Math.random() * usernames.length)],
        details: `Operación de prueba ${i}`,
        timestamp: timestamp,
        ipAddress: `192.168.1.${Math.floor(Math.random() * 255)}`
    });
    
    // Insertar en lotes de 1000
    if (auditLogs.length === 1000) {
        db.audit_logs.insertMany(auditLogs);
        auditLogs.length = 0;
        print(`Insertados ${i + 1} logs de auditoría...`);
    }
}
if (auditLogs.length > 0) {
    db.audit_logs.insertMany(auditLogs);
}

// Generar metadatos de documentos (asumiendo que hay proyectos con IDs 1-100000)
print('Generando metadatos de documentos...');
const tipos = ['PDF', 'DOCX', 'XLSX', 'PPTX', 'TXT', 'IMAGE'];
const documentMetadata = [];

// Asociar documentos a proyectos (promedio 2-3 documentos por proyecto)
for (let projectId = 1; projectId <= 100000; projectId++) {
    const numDocs = Math.floor(Math.random() * 3) + 1; // 1-3 documentos por proyecto
    
    for (let j = 0; j < numDocs; j++) {
        documentMetadata.push({
            project_id: projectId,
            tipo: tipos[Math.floor(Math.random() * tipos.length)],
            fileId: new ObjectId().toString(),
            fechaCreacion: new Date(Date.now() - Math.random() * 180 * 24 * 60 * 60 * 1000),
            tamano: Math.floor(Math.random() * 10 * 1024 * 1024) + 1024 // 1KB - 10MB
        });
    }
    
    // Insertar en lotes de 5000
    if (documentMetadata.length >= 5000) {
        db.document_metadata.insertMany(documentMetadata);
        documentMetadata.length = 0;
        if (projectId % 10000 === 0) {
            print(`Procesados ${projectId} proyectos...`);
        }
    }
}

if (documentMetadata.length > 0) {
    db.document_metadata.insertMany(documentMetadata);
}

// Habilitar profiler para identificar consultas lentas
print('Configurando profiler de MongoDB...');
db.setProfilingLevel(1, { slowms: 100 });
print('Profiler configurado: nivel 1, slowms: 100');

// Estadísticas finales
print('\n=== Estadísticas ===');
print('Logs de auditoría:', db.audit_logs.countDocuments());
print('Metadatos de documentos:', db.document_metadata.countDocuments());
print('Índices creados en audit_logs:', db.audit_logs.getIndexes().length);
print('Índices creados en document_metadata:', db.document_metadata.getIndexes().length);

print('\nDatos de prueba generados exitosamente!');
