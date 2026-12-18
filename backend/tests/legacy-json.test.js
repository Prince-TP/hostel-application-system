const test = require('node:test');
const assert = require('node:assert/strict');
const { legacyJson } = require('../src/lib/errors');

test('legacy API serialization preserves snake_case fields and strips secrets', () => {
  const result = legacyJson({
    availableRoomsCount: 2,
    createdAt: new Date('2026-01-02T03:04:05.000Z'),
    dateOfBirth: new Date('2002-03-04T00:00:00.000Z'),
    password: 'never-return-this',
    tokenHash: 'never-return-this-either',
    _count: { applications: 4, bookings: 2 },
    managedHostels: [{ hostel: { id: 7, name: 'North Hall' } }],
  });

  assert.deepEqual(result, {
    available_rooms_count: 2,
    created_at: '2026-01-02T03:04:05.000Z',
    date_of_birth: '2002-03-04',
    applications_count: 4,
    bookings_count: 2,
    managed_hostels: [{ id: 7, name: 'North Hall' }],
  });
});
