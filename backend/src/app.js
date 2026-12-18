require('dotenv').config({ path: require('node:path').resolve(__dirname, '../.env') });

const express = require('express');
const path = require('node:path');
const swaggerUi = require('swagger-ui-express');
const prismaClient = require('./db');
const { createApiRouter } = require('./routes');
const { errorHandler } = require('./lib/errors');

function createApp({ prisma = prismaClient } = {}) {
  const app = express();
  const allowedOrigins = new Set([
    ...(process.env.FRONTEND_ORIGINS || 'http://localhost:5173')
      .split(',')
      .map((origin) => origin.trim())
      .filter(Boolean),
    'https://hosteapp.vercel.app',
  ]);
  app.disable('x-powered-by');
  app.set('trust proxy', 1);
  app.use((req, res, next) => {
    res.setHeader('Vary', 'Origin');
    const origin = req.get('origin');
    const isAllowedOrigin = origin && allowedOrigins.has(origin);
    if (isAllowedOrigin) {
      res.setHeader('Access-Control-Allow-Origin', origin);
      res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type, Accept');
      res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PATCH, PUT, DELETE, OPTIONS');
      res.setHeader('Access-Control-Max-Age', '600');
    }
    if (req.method === 'OPTIONS') return res.sendStatus(origin && !isAllowedOrigin ? 403 : 204);
    return next();
  });
  app.use(express.json({ limit: '1mb' }));
  app.use('/docs', express.static(path.resolve(__dirname, 'docs'), { index: false }));
  app.use('/swagger', express.static(path.resolve(__dirname, 'docs/swagger-ui'), { index: false }));
  app.use('/swagger', swaggerUi.serve, swaggerUi.setup(null, {
    swaggerOptions: { url: '/docs/openapi.yaml' },
  }));
  app.use('/api', createApiRouter(prisma));
  app.get('/healthz', async (req, res) => {
    try {
      await prisma.$queryRaw`SELECT 1`;
      return res.json({ status: 'ok', database: 'connected' });
    } catch (error) {
      return res.status(503).json({ status: 'error', database: 'disconnected' });
    }
  });
  app.get('/', (req, res) => res.redirect(302, '/swagger/'));
  app.use((req, res) => res.status(404).json({ success: false, message: 'Not Found' }));
  app.use(errorHandler);
  return app;
}

module.exports = createApp();
module.exports.createApp = createApp;
