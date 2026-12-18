class HttpError extends Error {
  constructor(status, message, errors) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.errors = errors;
  }
}

function fail(status, message, errors) {
  throw new HttpError(status, message, errors);
}

function ensure(condition, status, message, errors) {
  if (!condition) fail(status, message, errors);
}

function asyncRoute(handler) {
  return (req, res, next) => Promise.resolve(handler(req, res, next)).catch(next);
}

function sendSuccess(res, data, message = 'Request completed.', status = 200) {
  return res.status(status).json({
    success: true,
    message,
    data: legacyJson(data),
  });
}

function legacyJson(value, key = '') {
  if (value === null || value === undefined) return value;
  if (value instanceof Date) {
    const dateOnly = ['dateOfBirth', 'checkInDate', 'checkOutDate', 'paymentDate', 'vacateDate'].includes(key);
    return dateOnly ? value.toISOString().slice(0, 10) : value.toISOString();
  }
  if (Array.isArray(value)) return value.map((item) => legacyJson(item, key));
  if (typeof value === 'object' && typeof value.toJSON === 'function') {
    return legacyJson(value.toJSON(), key);
  }
  if (typeof value === 'object') {
    const result = {};
    for (const [property, child] of Object.entries(value)) {
      if (['password', 'passwordHash', 'rememberToken', 'tokenHash', 'abilities'].includes(property)) continue;
      if (property === '_count' && child && typeof child === 'object') {
        for (const [relation, count] of Object.entries(child)) {
          result[`${relation}_count`] = count;
        }
        continue;
      }
      const snake = property.replace(/[A-Z]/g, (letter) => `_${letter.toLowerCase()}`);
      if (property === 'managedHostels' && Array.isArray(child)) {
        result[snake] = child.map((item) => legacyJson(item.hostel || item, property));
        continue;
      }
      result[snake] = legacyJson(child, property);
    }
    return result;
  }
  return value;
}

function errorHandler(error, req, res, next) {
  if (res.headersSent) return next(error);
  if (error instanceof HttpError) {
    const body = { success: false, message: error.message };
    if (error.errors) body.errors = error.errors;
    return res.status(error.status).json(body);
  }
  if (error && error.code === 'P2002') {
    const field = Array.isArray(error.meta && error.meta.target) ? error.meta.target[0] : 'field';
    return res.status(422).json({
      message: `The ${field} has already been taken.`,
      errors: { [field]: [`The ${field} has already been taken.`] },
    });
  }
  if (error && error.code === 'P2025') {
    return res.status(404).json({ success: false, message: 'Resource not found.' });
  }
  if (error && error.type === 'entity.parse.failed') {
    return res.status(400).json({ success: false, message: 'The request body contains invalid JSON.' });
  }
  console.error('[api] Request failed unexpectedly.');
  return res.status(500).json({ success: false, message: 'Server Error' });
}

module.exports = { HttpError, fail, ensure, asyncRoute, sendSuccess, legacyJson, errorHandler };
