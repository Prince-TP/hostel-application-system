const { ensure } = require('./errors');

function hasRole(user, ...roles) {
  return Boolean(user && roles.includes(user.role));
}

function requireRole(user, ...roles) {
  ensure(hasRole(user, ...roles), 403, 'Your account does not have permission to do this.');
  return user;
}

function canManageHostel(user, hostelId, managedHostelIds = []) {
  return hasRole(user, 'admin') || (hasRole(user, 'manager') && managedHostelIds.includes(Number(hostelId)));
}

function assertRecordAccess(user, ownerId, hostelId, managedHostelIds = []) {
  ensure(
    hasRole(user, 'admin')
      || (hasRole(user, 'student') && Number(ownerId) === user.id)
      || (hasRole(user, 'manager') && managedHostelIds.includes(Number(hostelId))),
    403,
    'Your account does not have permission to do this.',
  );
}

module.exports = { hasRole, requireRole, canManageHostel, assertRecordAccess };
