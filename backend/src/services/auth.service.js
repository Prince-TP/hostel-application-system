const crypto = require('node:crypto');
const bcrypt = require('bcryptjs');
const { digestToken } = require('../middleware/auth');

function isLegacySha256(hash) {
  return typeof hash === 'string' && /^[a-f0-9]{64}$/i.test(hash);
}

function verifyLegacySha256(password, hash) {
  const actual = Buffer.from(crypto.createHash('sha256').update(password).digest('hex').toLowerCase());
  const expected = Buffer.from(hash.toLowerCase());
  return actual.length === expected.length && crypto.timingSafeEqual(actual, expected);
}

async function verifyPassword(password, hash) {
  if (isLegacySha256(hash)) return { valid: verifyLegacySha256(password, hash), legacy: true };
  return { valid: await bcrypt.compare(password, hash), legacy: false };
}

async function issueToken(prisma, userId) {
  const token = crypto.randomBytes(32).toString('hex');
  const expiresAt = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000);
  await prisma.authToken.create({
    data: { userId, tokenHash: digestToken(token), name: 'hostel-web', abilities: ['*'], expiresAt },
  });
  return token;
}

module.exports = { isLegacySha256, verifyLegacySha256, verifyPassword, issueToken };
