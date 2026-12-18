const test = require('node:test');
const assert = require('node:assert/strict');
const { once } = require('node:events');
const { createApp } = require('../src/app');
const { digestToken } = require('../src/middleware/auth');

function fakePrisma() {
  const user = { id: 4, role: 'admin', status: 'active', managedHostels: [] };
  return {
    $queryRaw: async () => [{ '?column?': 1 }],
    authToken: {
      findUnique: async ({ where }) => where.tokenHash === digestToken('test-token')
        ? { id: 12, expiresAt: new Date(Date.now() + 60_000), user }
        : null,
    },
    hostel: {
      findMany: async () => [{ id: 1, name: 'Campus Hostel', status: 'active' }],
    },
    room: { count: async () => 1, findMany: async () => [{ currentOccupancy: 0, capacity: 2 }] },
  };
}

test('API entry points respond with expected public health and catalog shapes', async (t) => {
  const app = createApp({ prisma: fakePrisma() });
  const server = app.listen(0);
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;

  const root = await fetch(base, { redirect: 'manual' });
  assert.equal(root.status, 302);
  assert.equal(root.headers.get('location'), '/swagger/');

  const index = await fetch(`${base}/api/v1`);
  assert.equal(index.status, 200);
  const indexData = (await index.json()).data;
  assert.equal(indexData.version, 'v1');

  const swagger = await fetch(`${base}/swagger`);
  assert.equal(swagger.status, 200);
  assert.match(await swagger.text(), /swagger-ui/i);

  const swaggerConfig = await fetch(`${base}/swagger/swagger-ui-init.js`);
  assert.equal(swaggerConfig.status, 200);
  assert.match(await swaggerConfig.text(), /\/docs\/openapi\.yaml/);

  for (const asset of [
    'swagger-ui.css',
    'swagger-ui-bundle.js',
    'swagger-ui-standalone-preset.js',
    'favicon-32x32.png',
    'favicon-16x16.png',
  ]) {
    const response = await fetch(`${base}/swagger/${asset}`);
    assert.equal(response.status, 200);
    assert.doesNotMatch(response.headers.get('content-type'), /text\/html/);
    if (asset.endsWith('.js') || asset.endsWith('.css')) {
      assert.doesNotMatch(await response.text(), /^\s*<!doctype html/i);
    }
  }

  const openapi = await fetch(`${base}/docs/openapi.yaml`);
  assert.equal(openapi.status, 200);
  assert.match(await openapi.text(), /^openapi: 3\.0\.3/m);

  const postman = await fetch(`${base}/docs/smart-hostel.postman_collection.json`);
  assert.equal(postman.status, 200);
  assert.equal((await postman.json()).info.name, 'Smart Hostel API');

  const hostels = await fetch(`${base}/api/v1/hostels`);
  assert.equal(hostels.status, 200);
  assert.equal((await hostels.json()).data[0].name, 'Campus Hostel');

  const health = await fetch(`${base}/api/health`);
  assert.equal(health.status, 200);
  assert.deepEqual(await health.json(), { ok: true, database: 'connected' });

  const protectedResponse = await fetch(`${base}/api/v1/applications`);
  assert.equal(protectedResponse.status, 401);
  assert.equal((await protectedResponse.json()).message, 'Unauthenticated.');
});

test('CORS allows configured and deployed frontend origins and rejects arbitrary origins', async (t) => {
  const app = createApp({ prisma: fakePrisma() });
  const server = app.listen(0);
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;

  const allowed = await fetch(`${base}/api/v1`, {
    method: 'OPTIONS',
    headers: {
      origin: 'http://localhost:5173',
      'access-control-request-method': 'POST',
    },
  });
  assert.equal(allowed.status, 204);
  assert.equal(allowed.headers.get('access-control-allow-origin'), 'http://localhost:5173');

  const deployedFrontend = await fetch(`${base}/api/v1`, {
    method: 'OPTIONS',
    headers: {
      origin: 'https://hosteapp.vercel.app',
      'access-control-request-method': 'POST',
      'access-control-request-headers': 'content-type',
    },
  });
  assert.equal(deployedFrontend.status, 204);
  assert.equal(deployedFrontend.headers.get('access-control-allow-origin'), 'https://hosteapp.vercel.app');

  const rejected = await fetch(`${base}/api/v1`, {
    method: 'OPTIONS',
    headers: {
      origin: 'https://untrusted.example',
      'access-control-request-method': 'POST',
    },
  });
  assert.equal(rejected.status, 403);
  assert.equal(rejected.headers.get('access-control-allow-origin'), null);
});

test('manager room filters cannot expand beyond assigned hostels', async (t) => {
  const prisma = fakePrisma();
  const manager = {
    id: 8,
    role: 'manager',
    status: 'active',
    managedHostels: [{ hostelId: 1 }],
  };
  prisma.authToken.findUnique = async ({ where }) => where.tokenHash === digestToken('manager-token')
    ? { id: 20, expiresAt: new Date(Date.now() + 60_000), user: manager }
    : null;
  const roomQueries = [];
  prisma.room.findMany = async ({ where }) => {
    roomQueries.push(where);
    return [];
  };
  const app = createApp({ prisma });
  const server = app.listen(0);
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}/api/v1/rooms`;
  const headers = { authorization: 'Bearer manager-token' };

  const assigned = await fetch(`${base}?hostel_id=1`, { headers });
  assert.equal(assigned.status, 200);
  assert.deepEqual(roomQueries[0].hostelId, { in: [1] });

  const unassigned = await fetch(`${base}?hostel_id=999`, { headers });
  assert.equal(unassigned.status, 200);
  assert.deepEqual(roomQueries[1].hostelId, { in: [] });
});

test('legacy-style payments can be recorded against a hostel without a booking', async (t) => {
  const prisma = fakePrisma();
  prisma.hostel.findUnique = async ({ where }) => where.id === 5 ? { id: 5 } : null;
  prisma.user = { findUnique: async ({ where }) => where.id === 4 ? { id: 4 } : null };
  let createdPayment;
  prisma.payment = {
    findUnique: async () => null,
    create: async ({ data }) => {
      createdPayment = data;
      return { id: 11, ...data };
    },
  };
  prisma.hostelNotification = { create: async () => ({ id: 1 }) };

  const app = createApp({ prisma });
  const server = app.listen(0);
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const response = await fetch(`http://127.0.0.1:${server.address().port}/api/v1/payments`, {
    method: 'POST',
    headers: {
      authorization: 'Bearer test-token',
      'content-type': 'application/json',
    },
    body: JSON.stringify({
      user_id: 4,
      hostel_id: 5,
      amount: 125000,
      payment_method: 'Bank transfer',
      transaction_ref: 'LEGACY-REF-11',
      academic_year: '2026/2027',
      semester: '1',
      payment_date: '2026-08-15',
    }),
  });

  assert.equal(response.status, 201);
  assert.equal(createdPayment.userId, 4);
  assert.equal(createdPayment.hostelId, 5);
  assert.equal(createdPayment.bookingId, null);
});

test('protected route invokes the API handler for a valid bearer token', async (t) => {
  const prisma = fakePrisma();
  prisma.hostel.findMany = async () => [{ id: 1, name: 'Campus Hostel', status: 'active' }];
  const app = createApp({ prisma });
  const server = app.listen(0);
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const response = await fetch(`http://127.0.0.1:${server.address().port}/api/v1/hostels`, {
    headers: { authorization: 'Bearer test-token' },
  });
  assert.equal(response.status, 200);
});

test('all Laravel v1 protected route shapes are registered behind authentication', async (t) => {
  const app = createApp({ prisma: fakePrisma() });
  const server = app.listen(0);
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}/api/v1`;
  const endpoints = [
    ['POST', '/auth/logout'], ['GET', '/auth/me'], ['GET', '/profile'], ['PATCH', '/profile'], ['GET', '/dashboard'],
    ['POST', '/hostels'], ['PATCH', '/hostels/1'], ['PUT', '/hostels/1'], ['DELETE', '/hostels/1'],
    ['POST', '/rooms'], ['PATCH', '/rooms/1'], ['PUT', '/rooms/1'], ['DELETE', '/rooms/1'],
    ['POST', '/managers'], ['PATCH', '/managers/1'],
    ['GET', '/applications'], ['POST', '/applications'], ['GET', '/applications/1'],
    ['PATCH', '/applications/1'], ['DELETE', '/applications/1'], ['PATCH', '/applications/1/decision'],
    ['GET', '/bookings'], ['POST', '/bookings'], ['GET', '/bookings/1'], ['PATCH', '/bookings/1'], ['DELETE', '/bookings/1'],
    ['GET', '/payments'], ['POST', '/payments'], ['GET', '/payments/1'], ['PATCH', '/payments/1'], ['DELETE', '/payments/1'],
    ['GET', '/students'], ['PATCH', '/students/1'], ['DELETE', '/students/1'],
    ['GET', '/notifications'], ['POST', '/notifications'], ['PATCH', '/notifications/1/read'],
    ['GET', '/complaints'], ['POST', '/complaints'], ['PATCH', '/complaints/1'],
    ['GET', '/vacate-requests'], ['POST', '/vacate-requests'], ['PATCH', '/vacate-requests/1'],
  ];
  for (const [method, path] of endpoints) {
    const response = await fetch(`${base}${path}`, { method });
    assert.equal(response.status, 401, `${method} ${path} should be routed and require authentication`);
  }
});
