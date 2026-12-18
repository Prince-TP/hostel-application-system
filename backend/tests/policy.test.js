const test = require('node:test');
const assert = require('node:assert/strict');
const { hasRole, requireRole, canManageHostel, assertRecordAccess } = require('../src/lib/policy');
const { HttpError } = require('../src/lib/errors');
const { validate } = require('../src/lib/validation');
const { isLegacySha256, verifyLegacySha256 } = require('../src/services/auth.service');

test('role and hostel ownership policies keep manager access scoped', () => {
  const manager = { id: 3, role: 'manager' };
  assert.equal(hasRole(manager, 'admin', 'manager'), true);
  assert.equal(canManageHostel(manager, 8, [8, 9]), true);
  assert.equal(canManageHostel(manager, 10, [8, 9]), false);
  assert.equal(canManageHostel({ role: 'admin' }, 10), true);
  assert.throws(() => requireRole(manager, 'admin'), HttpError);
});

test('record access enforces owner and assigned-hostel boundaries', () => {
  assert.doesNotThrow(() => assertRecordAccess({ id: 4, role: 'student' }, 4, 2));
  assert.throws(() => assertRecordAccess({ id: 4, role: 'student' }, 5, 2), (error) => error.status === 403);
  assert.doesNotThrow(() => assertRecordAccess({ id: 6, role: 'manager' }, 5, 2, [2]));
  assert.throws(() => assertRecordAccess({ id: 6, role: 'manager' }, 5, 3, [2]), (error) => error.status === 403);
});

test('request validation parses compatible fields and emits Laravel-style errors', () => {
  const result = validate(
    { name: '  Sam  ', year_of_study: '3', status: 'active' },
    { name: { required: true, type: 'string', max: 10 }, year_of_study: { type: 'integer', min: 1, max: 12 }, status: { type: 'enum', values: ['active', 'suspended'] } },
  );
  assert.deepEqual(result, { name: 'Sam', year_of_study: 3, status: 'active' });
  assert.throws(() => validate({ name: '' }, { name: { required: true, type: 'string' } }), (error) => {
    assert.equal(error.status, 422);
    assert.ok(error.errors.name);
    return true;
  });
});

test('legacy SHA-256 authentication verification is constant-time and recognizes old hashes', () => {
  const known = '5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8';
  assert.equal(isLegacySha256(known), true);
  assert.equal(verifyLegacySha256('password', known), true);
  assert.equal(verifyLegacySha256('incorrect', known), false);
  assert.equal(isLegacySha256('not-a-hash'), false);
});
