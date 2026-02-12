/**
 * Stress Test (Prueba de Estrés)
 * Objetivo: Encontrar el límite y el cuello de botella (CPU, BD, pool, locks, índices)
 * Duración: 15-30 minutos
 * Usuarios: Escalones 50 → 100 → 150/200 (hasta degradación clara)
 */
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const errorRate = new Rate('errors');
const responseTime = new Trend('response_time');

export const options = {
  stages: [
    { duration: '5m', target: 50 },   // Escalón 1: 50 usuarios
    { duration: '5m', target: 100 },  // Escalón 2: 100 usuarios
    { duration: '5m', target: 150 },  // Escalón 3: 150 usuarios
    { duration: '5m', target: 200 },  // Escalón 4: 200 usuarios (hasta degradación)
    { duration: '5m', target: 0 },    // Ramp-down
  ],
  thresholds: {
    http_req_duration: ['p(95)<1000', 'p(99)<2000'], // Más permisivo para estrés
    errors: ['rate<0.05'], // Hasta 5% de errores en estrés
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

  const params = {
    headers: {
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
  };

  sleep(0.5);

  // Mezcla de operaciones para encontrar cuellos de botella
  const rand = Math.random();

  if (rand < 0.60) {
    // 60% lecturas
    const res = http.get(`${BASE_URL}/api/projects`, params);
    check(res, {
      'get projects status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
  } else if (rand < 0.75) {
    // 15% búsquedas
    const keywords = ['test', 'proyecto', 'IT'];
    const keyword = keywords[Math.floor(Math.random() * keywords.length)];
    const res = http.get(`${BASE_URL}/api/projects/search?keyword=${keyword}`, params);
    check(res, {
      'search status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
  } else if (rand < 0.90) {
    // 15% detalle
    const res = http.get(`${BASE_URL}/api/projects/1`, params);
    check(res, {
      'project detail status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
  } else {
    // 10% escrituras (más escrituras para probar locks)
    const projectData = {
      nombre: `Stress Test ${Date.now()}`,
      codigo: `STRESS-${Math.floor(Math.random() * 100000)}`,
      tipo: 'IT',
      activo: true,
    };
    const res = http.post(`${BASE_URL}/api/projects`, JSON.stringify(projectData), params);
    check(res, {
      'create project status is 200 or 201': (r) => r.status === 200 || r.status === 201,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
  }

  sleep(0.5);
}
