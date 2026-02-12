/**
 * Quick Performance Test (Prueba Rápida)
 * Objetivo: Verificación rápida de funcionalidad básica
 * Duración: ~2 minutos
 * Usuarios: 1-2 concurrentes
 */
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate } from 'k6/metrics';

const errorRate = new Rate('errors');

export const options = {
  stages: [
    { duration: '30s', target: 1 },  // Ramp-up rápido a 1 usuario
    { duration: '1m', target: 2 },   // Mantener 2 usuarios por 1 minuto
    { duration: '30s', target: 0 },  // Ramp-down rápido
  ],
  thresholds: {
    'http_req_duration': ['p(95)<2000', 'p(99)<5000'], // Más permisivo para prueba rápida
    'errors': ['rate<0.05'], // Hasta 5% de errores
    'http_req_failed': ['rate<0.05'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';

let authToken = '';

export function setup() {
  // Login inicial para obtener token
  const loginRes = http.post(`${BASE_URL}/api/auth/login`, JSON.stringify({
    username: 'integrationuser',
    password: 'password'
  }), {
    headers: { 'Content-Type': 'application/json' },
  });

  // Mostrar información de debug
  console.log(`Login Status: ${loginRes.status}`);
  
  if (loginRes.status === 200) {
    try {
      const body = JSON.parse(loginRes.body);
      if (body.token) {
        console.log(`Token obtenido exitosamente (longitud: ${body.token.length})`);
        return { token: body.token };
      } else {
        console.error(`ERROR: No se encontró 'token' en la respuesta. Respuesta completa: ${loginRes.body}`);
        return { token: null };
      }
    } catch (e) {
      console.error(`ERROR: No se pudo parsear la respuesta JSON: ${e.message}`);
      console.error(`Respuesta completa: ${loginRes.body}`);
      return { token: null };
    }
  } else {
    console.error(`ERROR: Login falló con status ${loginRes.status}`);
    console.error(`Respuesta: ${loginRes.body}`);
    return { token: null };
  }
}

export default function(data) {
  if (!data || !data.token) {
    console.error('No se pudo obtener token de autenticación en setup()');
    console.error('Datos recibidos:', JSON.stringify(data));
    return;
  }

  const params = {
    headers: {
      'Authorization': `Bearer ${data.token}`,
      'Content-Type': 'application/json',
    },
  };

  // 1. Health check (público) - rápido
  let res = http.get(`${BASE_URL}/health`, params);
  check(res, {
    'health status is 200': (r) => r.status === 200,
    'health response time < 500ms': (r) => r.timings.duration < 500,
  }) || errorRate.add(1);

  sleep(0.5);

  // 2. Login - verificar que funciona
  res = http.post(`${BASE_URL}/api/auth/login`, JSON.stringify({
    username: 'integrationuser',
    password: 'password'
  }), {
    headers: { 'Content-Type': 'application/json' },
  });
  check(res, {
    'login status is 200': (r) => r.status === 200,
    'login response time < 1000ms': (r) => r.timings.duration < 1000,
    'login returns token': (r) => JSON.parse(r.body).token !== undefined,
  }) || errorRate.add(1);

  sleep(0.5);

  // 3. Listado de proyectos (solo verificar que responde, sin check de tiempo estricto)
  res = http.get(`${BASE_URL}/api/projects`, params);
  check(res, {
    'get projects status is 200': (r) => r.status === 200,
  }) || errorRate.add(1);

  sleep(0.5);

  // 4. Búsqueda (solo verificar que responde)
  res = http.get(`${BASE_URL}/api/projects/search?keyword=test`, params);
  check(res, {
    'search status is 200': (r) => r.status === 200,
  }) || errorRate.add(1);

  sleep(0.5);
}

export function teardown(data) {
  console.log('Quick test completado');
}
