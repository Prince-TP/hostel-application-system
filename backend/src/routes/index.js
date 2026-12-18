const express = require('express');
const { asyncRoute, sendSuccess } = require('../lib/errors');
const { createAuthMiddleware, createOptionalAuthMiddleware } = require('../middleware/auth');
const { createAuthRouter } = require('./auth');
const { createCatalogRouter } = require('./catalog');
const { createApplicationRouter } = require('./applications');
const { createOperationsRouter } = require('./operations');

function createApiRouter(prisma) {
  const router = express.Router();
  const auth = createAuthMiddleware(prisma);
  const optionalAuth = createOptionalAuthMiddleware(prisma);

  router.get('/health', asyncRoute(async (req, res) => {
    try {
      await prisma.$queryRaw`SELECT 1`;
      return res.json({ ok: true, database: 'connected' });
    } catch (error) {
      return res.status(503).json({ ok: false, database: 'disconnected' });
    }
  }));
  router.get('/v1', (req, res) => {
    const base = `${req.protocol}://${req.get('host')}`;
    return sendSuccess(res, {
      version: 'v1',
      public_endpoints: ['/api/health', '/api/v1/hostels', '/api/v1/rooms', '/api/v1/auth/register', '/api/v1/auth/login'],
      documentation: {
        swagger_ui: `${base}/swagger`,
        openapi: `${base}/docs/openapi.yaml`,
        postman_collection: `${base}/docs/smart-hostel.postman_collection.json`,
      },
    }, 'Smart Hostel API is operational.');
  });

  router.use('/v1', (req, res, next) => {
    req.prisma = prisma;
    next();
  });
  router.use('/v1', createAuthRouter(prisma, auth));
  router.use('/v1', optionalAuth, createCatalogRouter(prisma, auth));
  router.use('/v1', createApplicationRouter(prisma, auth));
  router.use('/v1', createOperationsRouter(prisma, auth));
  return router;
}

module.exports = { createApiRouter };
