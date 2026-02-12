/**
 * Soak Test / Duración Test
 * Objetivo: Detectar leaks, degradación, crecimiento de conexiones/colas
 * Duración: 1-2 horas
 * Usuarios: 30-40% de la carga objetivo (ej. 20 usuarios)
 */
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend, Counter } from 'k6/metrics';

const errorRate = new Rate('errors');
const responseTime = new Trend('response_time');
const requestsCounter = new Counter('total_requests');

export const options = {
  stages: [
    { duration: '5m', target: 20 },   // Ramp-up a 20 usuarios
    { duration: '90m', target: 20 },  // Mantener 20 usuarios durante 1.5 horas
    { duration: '5m', target: 0 },    // Ramp-down
  ],
  thresholds: {
    http_req_duration: ['p(95)<400', 'p(99)<700'],
    errors: ['rate<0.01'],
    http_req_failed: ['rate<0.01'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';

export default function() {
  // Login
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
  responseTime.add(loginRes.timings.duration);
  requestsCounter.add(1);

  const params = {
    headers: {
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
  };

  sleep(1);

  // Mezcla realista pero sostenible
  const rand = Math.random();

  if (rand < 0.60) {
    // 60% lecturas
    const res = http.get(`${BASE_URL}/api/projects`, params);
    check(res, {
      'get projects status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
    requestsCounter.add(1);
  } else if (rand < 0.75) {
    // 15% búsquedas
    const keywords = ['test', 'proyecto', 'IT', 'I+D'];
    const keyword = keywords[Math.floor(Math.random() * keywords.length)];
    const res = http.get(`${BASE_URL}/api/projects/search?keyword=${keyword}`, params);
    check(res, {
      'search status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
    requestsCounter.add(1);
  } else if (rand < 0.95) {
    // 20% detalle
    const res = http.get(`${BASE_URL}/api/projects/1`, params);
    check(res, {
      'project detail status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
    requestsCounter.add(1);
  } else {
    // 5% escrituras ocasionales
    const projectData = {
      nombre: `Soak Test ${Date.now()}`,
      codigo: `SOAK-${Math.floor(Math.random() * 10000)}`,
      tipo: 'IT',
      activo: true,
    };
    const res = http.post(`${BASE_URL}/api/projects`, JSON.stringify(projectData), params);
    check(res, {
      'create project status is 200 or 201': (r) => r.status === 200 || r.status === 201,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
    requestsCounter.add(1);
  }

  sleep(2); // Más tiempo entre requests para prueba de duración
}
