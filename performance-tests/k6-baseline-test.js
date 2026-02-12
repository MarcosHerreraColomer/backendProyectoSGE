/**
 * Baseline Performance Test
 * Objetivo: Establecer referencia de p95 y recursos con carga normal
 * Duración: 10-15 minutos
 * Usuarios: 5 concurrentes
 */
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const errorRate = new Rate('errors');
const loginDuration = new Trend('login_duration');
const projectsListDuration = new Trend('projects_list_duration');
const searchDuration = new Trend('search_duration');
const projectDetailDuration = new Trend('project_detail_duration');

export const options = {
  stages: [
    { duration: '2m', target: 5 },  // Ramp-up a 5 usuarios
    { duration: '10m', target: 5 }, // Mantener 5 usuarios
    { duration: '2m', target: 0 }, // Ramp-down
  ],
  thresholds: {
    http_req_duration: ['p(95)<400', 'p(99)<1000'],
    errors: ['rate<0.01'],
    http_req_failed: ['rate<0.01'],
    login_duration: ['p(95)<500'],
    projects_list_duration: ['p(95)<400'],
    search_duration: ['p(95)<400'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';

export default function() {
  // 1. Login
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

  // 2. Listado de proyectos (60% de las lecturas)
  const projectsRes = http.get(`${BASE_URL}/api/projects`, params);
  check(projectsRes, {
    'get projects status is 200': (r) => r.status === 200,
  }) || errorRate.add(1);
  projectsListDuration.add(projectsRes.timings.duration);

  sleep(1);

  // 3. Búsqueda (15% de las lecturas)
  if (Math.random() < 0.15) {
    const searchRes = http.get(`${BASE_URL}/api/projects/search?keyword=test`, params);
    check(searchRes, {
      'search status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    searchDuration.add(searchRes.timings.duration);
    sleep(1);
  }

  // 4. Detalle de proyecto (si hay proyectos)
  if (Math.random() < 0.3) {
    const detailRes = http.get(`${BASE_URL}/api/projects/1`, params);
    check(detailRes, {
      'project detail status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    projectDetailDuration.add(detailRes.timings.duration);
    sleep(1);
  }
}
