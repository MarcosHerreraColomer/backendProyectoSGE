/**
 * Load Test (Prueba de Carga)
 * Objetivo: Verificar que se cumplen p95 + errores < 1% con recursos estables
 * Duración: 20-30 minutos
 * Usuarios: Ramp-up 0 → 50 usuarios (10 min), mantener 15 min, ramp-down 5 min
 */
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const errorRate = new Rate('errors');
const loginDuration = new Trend('login_duration');
const projectsListDuration = new Trend('projects_list_duration');
const searchDuration = new Trend('search_duration');
const projectCreateDuration = new Trend('project_create_duration');
const projectUpdateDuration = new Trend('project_update_duration');

export const options = {
  stages: [
    { duration: '10m', target: 50 },  // Ramp-up 0 → 50 usuarios
    { duration: '15m', target: 50 },  // Mantener 50 usuarios
    { duration: '5m', target: 0 },    // Ramp-down
  ],
  thresholds: {
    http_req_duration: ['p(95)<400', 'p(99)<700'],
    errors: ['rate<0.01'], // Menos del 1% de errores
    http_req_failed: ['rate<0.01'],
    login_duration: ['p(95)<500'],
    projects_list_duration: ['p(95)<400'],
    search_duration: ['p(95)<400'],
    project_create_duration: ['p(95)<700'],
    project_update_duration: ['p(95)<700'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';

// Mezcla realista de operaciones según el plan:
// 60% lecturas (listado + detalle)
// 20% login/perfil
// 15% búsquedas o filtros
// 5% escrituras (alta/edición)

export default function() {
  // 20% login/perfil
  const loginRes = http.post(`${BASE_URL}/api/auth/login`, JSON.stringify({
    username: 'integrationuser',
    password: 'password'
  }), {
    headers: { 'Content-Type': 'application/json' },
  });

  const loginSuccess = check(loginRes, {
    'login status is 200': (r) => r.status === 200,
  });

  if (!loginSuccess) {
    errorRate.add(1);
    return;
  }

  const token = JSON.parse(loginRes.body).token;
  loginDuration.add(loginRes.timings.duration);

  const params = {
    headers: {
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
  };

  sleep(1);

  const rand = Math.random();

  if (rand < 0.60) {
    // 60% lecturas (listado + detalle)
    const projectsRes = http.get(`${BASE_URL}/api/projects`, params);
    check(projectsRes, {
      'get projects status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    projectsListDuration.add(projectsRes.timings.duration);

    // A veces ver detalle
    if (Math.random() < 0.3) {
      const detailRes = http.get(`${BASE_URL}/api/projects/1`, params);
      check(detailRes, {
        'project detail status is 200': (r) => r.status === 200,
      }) || errorRate.add(1);
      sleep(0.5);
    }
  } else if (rand < 0.75) {
    // 15% búsquedas o filtros
    const keywords = ['test', 'proyecto', 'IT', 'I+D', 'investigacion'];
    const keyword = keywords[Math.floor(Math.random() * keywords.length)];
    const searchRes = http.get(`${BASE_URL}/api/projects/search?keyword=${keyword}`, params);
    check(searchRes, {
      'search status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    searchDuration.add(searchRes.timings.duration);
  } else if (rand < 0.80) {
    // 5% escrituras (alta)
    const projectData = {
      nombre: `Proyecto Load Test ${Date.now()}`,
      codigo: `LOAD-${Math.floor(Math.random() * 10000)}`,
      tipo: 'IT',
      activo: true,
      fechaInicio: new Date().toISOString().split('T')[0],
      fechaFin: new Date(Date.now() + 180 * 24 * 60 * 60 * 1000).toISOString().split('T')[0],
    };
    const createRes = http.post(`${BASE_URL}/api/projects`, JSON.stringify(projectData), params);
    check(createRes, {
      'create project status is 200 or 201': (r) => r.status === 200 || r.status === 201,
    }) || errorRate.add(1);
    projectCreateDuration.add(createRes.timings.duration);
  } else {
    // 5% escrituras (edición) - solo si hay proyectos
    const updateRes = http.put(`${BASE_URL}/api/projects/1`, JSON.stringify({
      nombre: `Proyecto Actualizado ${Date.now()}`,
    }), params);
    check(updateRes, {
      'update project status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    projectUpdateDuration.add(updateRes.timings.duration);
  }

  sleep(1);
}
