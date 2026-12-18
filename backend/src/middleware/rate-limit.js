const { HttpError } = require('../lib/errors');

function createRateLimit({ limit = 10, windowMs = 60_000 } = {}) {
  const hits = new Map();
  return (req, res, next) => {
    const key = `${req.ip}:${req.path}`;
    const now = Date.now();
    const entry = hits.get(key);
    if (!entry || entry.resetAt <= now) {
      hits.set(key, { count: 1, resetAt: now + windowMs });
      return next();
    }
    if (entry.count >= limit) {
      const error = new HttpError(429, 'Too many requests. Please try again later.');
      return next(error);
    }
    entry.count += 1;
    return next();
  };
}

module.exports = { createRateLimit };
