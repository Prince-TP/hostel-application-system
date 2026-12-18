const express = require('express');
const bcrypt = require('bcryptjs');
const { asyncRoute, ensure, sendSuccess } = require('../lib/errors');
const { validate, safeId } = require('../lib/validation');
const { hasRole, requireRole, canManageHostel } = require('../lib/policy');

function stringArray(value, name) {
  if (value === undefined || value === null) return value;
  ensure(Array.isArray(value) && value.every((item) => typeof item === 'string' && item.length <= 80), 422, 'The given data was invalid.', {
    [name]: ['The field must be an array of strings.'],
  });
  return value;
}

function createCatalogRouter(prisma, auth) {
  const router = express.Router();

  router.get('/hostels', asyncRoute(async (req, res) => {
    const user = req.user;
    const where = {};
    if (!user || user.role === 'student') where.status = 'active';
    if (user && user.role === 'manager') where.id = { in: req.managedHostelIds };
    if (req.query.type) where.type = String(req.query.type);
    if (req.query.search) {
      where.OR = [
        { name: { contains: String(req.query.search), mode: 'insensitive' } },
        { location: { contains: String(req.query.search), mode: 'insensitive' } },
      ];
    }
    const hostels = await prisma.hostel.findMany({
      where,
      orderBy: { name: 'asc' },
    });
    const availableRooms = hostels.length
      ? await prisma.room.findMany({
        where: { hostelId: { in: hostels.map((hostel) => hostel.id) }, status: 'available' },
        select: { hostelId: true, currentOccupancy: true, capacity: true },
      })
      : [];
    const roomCounts = new Map(hostels.map((hostel) => [hostel.id, 0]));
    for (const room of availableRooms) {
      if (room.currentOccupancy < room.capacity) {
        roomCounts.set(room.hostelId, (roomCounts.get(room.hostelId) || 0) + 1);
      }
    }
    const withAvailable = hostels.map((hostel) => ({
      ...hostel,
      availableRoomsCount: roomCounts.get(hostel.id) || 0,
    }));
    return sendSuccess(res, withAvailable);
  }));

  router.get('/hostels/:hostel', asyncRoute(async (req, res) => {
    const id = safeId(req.params.hostel, 'hostel');
    const hostel = await prisma.hostel.findUnique({
      where: { id },
      include: { rooms: { orderBy: { roomNumber: 'asc' } } },
    });
    ensure(hostel, 404, 'Hostel not found.');
    const manager = req.user && req.user.role === 'manager';
    ensure(hostel.status === 'active' || (req.user && canManageHostel(req.user, id, req.managedHostelIds)), 404, 'Hostel not found.');
    if (manager) ensure(canManageHostel(req.user, id, req.managedHostelIds), 403, 'Your account does not have permission to do this.');
    return sendSuccess(res, hostel);
  }));

  router.post('/hostels', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const data = validate(req.body, {
      name: { required: true, type: 'string', max: 150 },
      type: { required: true, type: 'enum', values: ['male', 'female', 'mixed'] },
      location: { type: 'string', nullable: true, max: 200 },
      description: { type: 'string', nullable: true },
      warden_name: { type: 'string', nullable: true, max: 150 },
      warden_phone: { type: 'string', nullable: true, max: 50 },
      total_capacity: { type: 'integer', min: 0 },
      status: { type: 'enum', values: ['active', 'inactive'] },
    });
    const amenities = stringArray(req.body.amenities, 'amenities');
    if (amenities !== undefined) ensure(amenities.every((item) => item.length <= 80), 422, 'The given data was invalid.');
    const hostel = await prisma.hostel.create({
      data: {
        name: data.name, type: data.type, location: data.location ?? null,
        description: data.description ?? null, wardenName: data.warden_name ?? null,
        wardenPhone: data.warden_phone ?? null, totalCapacity: data.total_capacity ?? 0,
        amenities: amenities ?? [], status: data.status ?? 'active',
      },
    });
    return sendSuccess(res, hostel, 'Hostel created.', 201);
  }));

  const updateHostel = asyncRoute(async (req, res) => {
    const id = safeId(req.params.hostel, 'hostel');
    const hostel = await prisma.hostel.findUnique({ where: { id } });
    ensure(hostel, 404, 'Hostel not found.');
    ensure(canManageHostel(req.user, id, req.managedHostelIds), 403, 'Your account does not have permission to do this.');
    const data = validate(req.body, {
      name: { type: 'string', max: 150 },
      type: { type: 'enum', values: ['male', 'female', 'mixed'] },
      location: { type: 'string', nullable: true, max: 200 },
      description: { type: 'string', nullable: true },
      warden_name: { type: 'string', nullable: true, max: 150 },
      warden_phone: { type: 'string', nullable: true, max: 50 },
      total_capacity: { type: 'integer', min: 0 },
      status: { type: 'enum', values: ['active', 'inactive'] },
    });
    const update = {};
    for (const [source, target] of Object.entries({
      name: 'name', type: 'type', location: 'location', description: 'description',
      warden_name: 'wardenName', warden_phone: 'wardenPhone',
      total_capacity: 'totalCapacity', status: 'status',
    })) {
      if (Object.prototype.hasOwnProperty.call(data, source)) update[target] = data[source];
    }
    const amenities = stringArray(req.body.amenities, 'amenities');
    if (amenities !== undefined) update.amenities = amenities ?? [];
    return sendSuccess(res, await prisma.hostel.update({ where: { id }, data: update }), 'Hostel updated.');
  });
  router.patch('/hostels/:hostel', auth, updateHostel);
  router.put('/hostels/:hostel', auth, updateHostel);

  router.delete('/hostels/:hostel', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.hostel, 'hostel');
    requireRole(req.user, 'admin');
    const [applicationHistory, roomHistory] = await Promise.all([
      prisma.accommodationApplication.count({ where: { hostelId: id } }),
      prisma.room.count({ where: { hostelId: id, bookings: { some: {} } } }),
    ]);
    ensure(applicationHistory === 0, 409, 'This hostel has application history and cannot be deleted.');
    ensure(roomHistory === 0, 409, 'This hostel has booking history and cannot be deleted.');
    await prisma.hostel.delete({ where: { id } });
    return sendSuccess(res, null, 'Hostel deleted.');
  }));

  router.get('/rooms', asyncRoute(async (req, res) => {
    const user = req.user;
    const where = {};
    if (!user || user.role === 'student') {
      where.status = 'available';
      where.currentOccupancy = { lt: 20 };
      where.hostel = { status: 'active' };
    }
    if (user && user.role === 'manager') where.hostelId = { in: req.managedHostelIds };
    if (req.query.hostel_id) {
      const requestedHostelId = safeId(String(req.query.hostel_id), 'hostel_id');
      if (user && user.role === 'manager') {
        where.hostelId = { in: req.managedHostelIds.includes(requestedHostelId) ? [requestedHostelId] : [] };
      } else {
        where.hostelId = requestedHostelId;
      }
    }
    if (req.query.type) where.type = String(req.query.type);
    if (req.query.max_price !== undefined && Number.isFinite(Number(req.query.max_price))) {
      where.pricePerSemester = { lte: Number(req.query.max_price) };
    }
    if (req.query.search) {
      where.OR = [
        { roomNumber: { contains: String(req.query.search), mode: 'insensitive' } },
        { hostel: { name: { contains: String(req.query.search), mode: 'insensitive' } } },
      ];
    }
    const rooms = await prisma.room.findMany({
      where,
      include: { hostel: { select: { id: true, name: true, type: true, location: true } } },
      orderBy: { pricePerSemester: 'asc' },
      take: 100,
    });
    const visibleRooms = !user || user.role === 'student'
      ? rooms.filter((room) => room.currentOccupancy < room.capacity)
      : rooms;
    return sendSuccess(res, visibleRooms);
  }));

  router.get('/rooms/:room', asyncRoute(async (req, res) => {
    const id = safeId(req.params.room, 'room');
    const room = await prisma.room.findUnique({
      where: { id }, include: { hostel: { select: { id: true, name: true, type: true, location: true, wardenName: true, wardenPhone: true } } },
    });
    ensure(room, 404, 'Room not found.');
    if (!req.user || req.user.role === 'student') {
      ensure(room.status !== 'maintenance' && room.hostel.status === 'active', 404, 'Room not found.');
    }
    if (req.user && req.user.role === 'manager') {
      ensure(canManageHostel(req.user, room.hostelId, req.managedHostelIds), 403, 'Your account does not have permission to do this.');
    }
    return sendSuccess(res, room);
  }));

  router.post('/rooms', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const data = validate(req.body, {
      hostel_id: { required: true, type: 'integer', min: 1 },
      room_number: { required: true, type: 'string', max: 50 },
      floor: { type: 'string', nullable: true, max: 20 },
      type: { required: true, type: 'enum', values: ['single', 'double', 'triple', 'quad', 'suite'] },
      capacity: { required: true, type: 'integer', min: 1, max: 20 },
      price_per_semester: { required: true, type: 'number', min: 0 },
      status: { type: 'enum', values: ['available', 'full', 'maintenance'] },
    });
    ensure(await prisma.hostel.findUnique({ where: { id: data.hostel_id } }), 422, 'The given data was invalid.', {
      hostel_id: ['The selected hostel does not exist.'],
    });
    const amenities = stringArray(req.body.amenities, 'amenities');
    const room = await prisma.room.create({
      data: {
        hostelId: data.hostel_id, roomNumber: data.room_number, floor: data.floor ?? null,
        type: data.type, capacity: data.capacity, pricePerSemester: data.price_per_semester,
        status: data.status ?? 'available', amenities: amenities ?? [],
      },
      include: { hostel: true },
    });
    return sendSuccess(res, room, 'Room created.', 201);
  }));

  const updateRoom = asyncRoute(async (req, res) => {
    const id = safeId(req.params.room, 'room');
    const room = await prisma.room.findUnique({ where: { id }, include: { hostel: true } });
    ensure(room, 404, 'Room not found.');
    ensure(canManageHostel(req.user, room.hostelId, req.managedHostelIds), 403, 'Your account does not have permission to do this.');
    const data = validate(req.body, {
      hostel_id: { type: 'integer', min: 1 },
      room_number: { type: 'string', max: 50 },
      floor: { type: 'string', nullable: true, max: 20 },
      type: { type: 'enum', values: ['single', 'double', 'triple', 'quad', 'suite'] },
      capacity: { type: 'integer', min: 1, max: 20 },
      price_per_semester: { type: 'number', min: 0 },
      status: { type: 'enum', values: ['available', 'full', 'maintenance'] },
    });
    if (data.capacity !== undefined) {
      ensure(data.capacity >= room.currentOccupancy, 422, 'Room capacity cannot be lower than its current occupancy.');
    }
    if (req.user.role === 'manager') {
      ensure((data.hostel_id ?? room.hostelId) === room.hostelId, 403, 'Managers cannot move rooms to another hostel.');
    }
    const update = {};
    for (const [source, target] of Object.entries({
      hostel_id: 'hostelId', room_number: 'roomNumber', floor: 'floor', type: 'type',
      capacity: 'capacity', price_per_semester: 'pricePerSemester', status: 'status',
    })) {
      if (Object.prototype.hasOwnProperty.call(data, source)) update[target] = data[source];
    }
    if (req.body.amenities !== undefined) update.amenities = stringArray(req.body.amenities, 'amenities') ?? [];
    if (data.hostel_id !== undefined) {
      ensure(await prisma.hostel.findUnique({ where: { id: data.hostel_id } }), 422, 'The selected hostel does not exist.');
    }
    const updated = await prisma.room.update({ where: { id }, data: update });
    await syncOccupancy(prisma, updated.id);
    return sendSuccess(res, await prisma.room.findUnique({ where: { id }, include: { hostel: true } }), 'Room updated.');
  });
  router.patch('/rooms/:room', auth, updateRoom);
  router.put('/rooms/:room', auth, updateRoom);

  router.delete('/rooms/:room', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.room, 'room');
    requireRole(req.user, 'admin');
    ensure(!(await prisma.booking.count({ where: { roomId: id } })), 409, 'This room has booking history and cannot be deleted.');
    await prisma.room.delete({ where: { id } });
    return sendSuccess(res, null, 'Room deleted.');
  }));

  router.post('/managers', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const data = validate(req.body, {
      name: { required: true, type: 'string', max: 150 },
      email: { required: true, type: 'string', email: true, max: 150 },
      password: { required: true, type: 'string', min: 8 },
      hostel_ids: { required: true, type: 'array', minItems: 1 },
    });
    const hostelIds = [...new Set(data.hostel_ids.map(Number))];
    ensure(hostelIds.length === data.hostel_ids.length && hostelIds.every(Number.isInteger), 422, 'The given data was invalid.', {
      hostel_ids: ['The hostel IDs must be distinct integers.'],
    });
    const matching = await prisma.hostel.count({ where: { id: { in: hostelIds } } });
    ensure(matching === hostelIds.length, 422, 'The given data was invalid.', { hostel_ids: ['One or more selected hostels do not exist.'] });
    const email = data.email.toLowerCase();
    ensure(!(await prisma.user.findUnique({ where: { email } })), 422, 'The given data was invalid.', { email: ['The email has already been taken.'] });
    const user = await prisma.user.create({
      data: {
        name: data.name, email, password: await bcrypt.hash(data.password, 12), role: 'manager', status: 'active',
        managedHostels: { create: hostelIds.map((hostelId) => ({ hostel: { connect: { id: hostelId } } })) },
      },
      include: { managedHostels: { select: { hostel: { select: { id: true, name: true } } } } },
    });
    return sendSuccess(res, user, 'Hostel manager created and assigned.', 201);
  }));

  router.patch('/managers/:user', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const id = safeId(req.params.user, 'user');
    const user = await prisma.user.findUnique({ where: { id } });
    ensure(user && user.role === 'manager', 404, 'Manager not found.');
    const data = validate(req.body, { hostel_ids: { required: true, type: 'array' } });
    const hostelIds = [...new Set(data.hostel_ids.map(Number))];
    ensure(hostelIds.length === data.hostel_ids.length && hostelIds.every(Number.isInteger), 422, 'The given data was invalid.');
    ensure(await prisma.hostel.count({ where: { id: { in: hostelIds } } }) === hostelIds.length, 422, 'The given data was invalid.');
    await prisma.$transaction([
      prisma.hostelManager.deleteMany({ where: { userId: id } }),
      ...hostelIds.map((hostelId) => prisma.hostelManager.create({ data: { userId: id, hostelId } })),
    ]);
    return sendSuccess(res, await prisma.user.findUnique({
      where: { id }, include: { managedHostels: { select: { hostel: { select: { id: true, name: true } } } } },
    }), 'Manager assignments updated.');
  }));

  return router;
}

async function syncOccupancy(prisma, roomId) {
  const currentOccupancy = await prisma.booking.count({
    where: { roomId, status: { in: ['confirmed', 'checked_in'] } },
  });
  const room = await prisma.room.findUnique({ where: { id: roomId } });
  if (!room) return;
  const status = room.status === 'maintenance' ? 'maintenance' : currentOccupancy >= room.capacity ? 'full' : 'available';
  return prisma.room.update({ where: { id: roomId }, data: { currentOccupancy, status } });
}

async function lockRoom(tx, roomId) {
  await tx.$queryRaw`SELECT "id" FROM "rooms" WHERE "id" = ${roomId} FOR UPDATE`;
  return tx.room.findUnique({ where: { id: roomId } });
}

module.exports = { createCatalogRouter, syncOccupancy, lockRoom };
