const crypto = require('node:crypto');
const { asyncRoute, ensure } = require('../lib/errors');

const digestToken = (token) => crypto.createHash('sha256').update(token).digest('hex');

function createAuthMiddleware(prisma) {
  return asyncRoute(async (req, res, next) => {
    const authorization = req.get('authorization') || '';
    const match = authorization.match(/^Bearer\s+(.+)$/i);
    if (!match) ensure(false, 401, 'Unauthenticated.');
    const token = match[1].trim();
    const record = await prisma.authToken.findUnique({
      where: { tokenHash: digestToken(token) },
      include: { user: { include: { managedHostels: { select: { hostelId: true } } } } },
    });
    ensure(record && record.expiresAt > new Date(), 401, 'Unauthenticated.');
    ensure(record.user.status === 'active', 403, 'This account is suspended. Contact the hostel administrator.');
    req.user = record.user;
    req.authTokenId = record.id;
    req.managedHostelIds = (record.user.managedHostels || []).map((item) => item.hostelId);
    next();
  });
}

function createOptionalAuthMiddleware(prisma) {
  return asyncRoute(async (req, res, next) => {
    const authorization = req.get('authorization') || '';
    const match = authorization.match(/^Bearer\s+(.+)$/i);
    if (!match) return next();
    const record = await prisma.authToken.findUnique({
      where: { tokenHash: digestToken(match[1].trim()) },
      include: { user: { include: { managedHostels: { select: { hostelId: true } } } } },
    });
    if (record && record.expiresAt > new Date() && record.user.status === 'active') {
      req.user = record.user;
      req.authTokenId = record.id;
      req.managedHostelIds = (record.user.managedHostels || []).map((item) => item.hostelId);
    }
    return next();
  });
}

module.exports = { createAuthMiddleware, createOptionalAuthMiddleware, digestToken };
