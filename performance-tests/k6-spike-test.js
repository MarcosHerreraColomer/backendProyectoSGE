/**
 * Spike Test (Prueba de Picos)
 * Objetivo: Ver recuperación después de un pico de carga (que vuelva a p95 normal)
 * Duración: 10-15 minutos
 * Usuarios: 10 → 150 usuarios en 60 segundos, luego mantener y reducir
 */
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const errorRate = new Rate('errors');
const responseTime = new Trend('response_time');

export const options = {
  stages: [
    { duration: '1m', target: 10 },   // Baseline: 10 usuarios
    { duration: '1m', target: 150 },   // SPIKE: 10 → 150 en 1 minuto
    { duration: '5m', target: 150 },   // Mantener pico
    { duration: '2m', target: 10 },    // Reducir a baseline
    { duration: '5m', target: 10 },    // Verificar recuperación
  ],
  thresholds: {
    http_req_duration: ['p(95)<500'], // Verificar que se recupera
    errors: ['rate<0.02'], // Hasta 2% durante spike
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

  // Operaciones variadas
  const rand = Math.random();

  if (rand < 0.60) {
    const res = http.get(`${BASE_URL}/api/projects`, params);
    check(res, {
      'get projects status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
  } else if (rand < 0.75) {
    const keywords = ['test', 'proyecto'];
    const keyword = keywords[Math.floor(Math.random() * keywords.length)];
    const res = http.get(`${BASE_URL}/api/projects/search?keyword=${keyword}`, params);
    check(res, {
      'search status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
  } else {
    const res = http.get(`${BASE_URL}/api/projects/1`, params);
    check(res, {
      'project detail status is 200': (r) => r.status === 200,
    }) || errorRate.add(1);
    responseTime.add(res.timings.duration);
  }

  sleep(0.5);
}
