/**
 * Smoke Performance Test
 * Objetivo: Verificar que todo mide y registra métricas, y no hay errores
 * Duración: 5-10 minutos
 * Usuarios: 1-2 concurrentes
 */
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate } from 'k6/metrics';

const errorRate = new Rate('errors');

export const options = {
  stages: [
    { duration: '2m', target: 1 },  // Ramp-up a 1 usuario
    { duration: '5m', target: 2 }, // Mantener 2 usuarios
    { duration: '1m', target: 0 }, // Ramp-down
  ],
  thresholds: {
    'http_req_duration': ['p(95)<400', 'p(99)<1000'],
    'errors': ['rate<0.01'], // Menos del 1% de errores
    'http_req_failed': ['rate<0.01'],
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
  console.log(`Login Response: ${loginRes.body}`);
  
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

  // 1. Health check (público)
  let res = http.get(`${BASE_URL}/health`, params);
  check(res, {
    'health status is 200': (r) => r.status === 200,
    'health response time < 200ms': (r) => r.timings.duration < 200,
  }) || errorRate.add(1);

  sleep(1);

  // 2. Login + carga de perfil
  res = http.post(`${BASE_URL}/api/auth/login`, JSON.stringify({
    username: 'integrationuser',
    password: 'password'
  }), {
    headers: { 'Content-Type': 'application/json' },
  });
  check(res, {
    'login status is 200': (r) => r.status === 200,
    'login response time < 500ms': (r) => r.timings.duration < 500,
    'login returns token': (r) => JSON.parse(r.body).token !== undefined,
  }) || errorRate.add(1);

  sleep(1);

  // 3. Listado de proyectos (lectura MySQL)
  res = http.get(`${BASE_URL}/api/projects`, params);
  check(res, {
    'get projects status is 200': (r) => r.status === 200,
    'get projects response time < 400ms': (r) => r.timings.duration < 400,
  }) || errorRate.add(1);

  sleep(1);

  // 4. Búsqueda (lectura MySQL con filtros)
  res = http.get(`${BASE_URL}/api/projects/search?keyword=test`, params);
  check(res, {
    'search status is 200': (r) => r.status === 200,
    'search response time < 400ms': (r) => r.timings.duration < 400,
  }) || errorRate.add(1);

  sleep(1);
}

export function teardown(data) {
  console.log('Smoke test completado');
}
