const express = require('express');
const { asyncRoute, ensure, sendSuccess } = require('../lib/errors');
const { validate, safeId } = require('../lib/validation');
const { requireRole } = require('../lib/policy');
const { syncOccupancy, lockRoom } = require('./catalog');

const listInclude = {
  user: { select: { id: true, name: true, email: true, registrationNumber: true, phone: true, gender: true } },
  hostel: { select: { id: true, name: true } },
  room: { select: { id: true, roomNumber: true, type: true, pricePerSemester: true } },
  reviewer: { select: { id: true, name: true } },
};

function createApplicationRouter(prisma, auth) {
  const router = express.Router();

  router.get('/applications', auth, asyncRoute(async (req, res) => {
    const where = {};
    if (req.user.role === 'student') where.userId = req.user.id;
    else if (req.user.role === 'manager') where.hostelId = { in: req.managedHostelIds };
    else requireRole(req.user, 'admin');
    if (req.query.status) where.status = String(req.query.status);
    const applications = await prisma.accommodationApplication.findMany({
      where, include: listInclude, orderBy: { appliedAt: 'desc' }, take: 200,
    });
    return sendSuccess(res, applications);
  }));

  router.post('/applications', auth, asyncRoute(async (req, res) => {
    const user = requireRole(req.user, 'student');
    const data = validate(req.body, {
      hostel_id: { required: true, type: 'integer', min: 1 },
      room_id: { type: 'integer', nullable: true, min: 1 },
      academic_year: { required: true, type: 'string', max: 20 },
      semester: { required: true, type: 'string', max: 20 },
      reason: { type: 'string', nullable: true, max: 3000 },
      special_needs: { type: 'string', nullable: true, max: 2000 },
      emergency_contact: { type: 'string', nullable: true, max: 150 },
      emergency_phone: { type: 'string', nullable: true, max: 50 },
    });
    const application = await prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT "id" FROM "users" WHERE "id" = ${user.id} FOR UPDATE`;
      const active = await tx.accommodationApplication.count({
        where: { userId: user.id, status: { in: ['pending', 'approved'] } },
      });
      ensure(active === 0, 409, 'You already have an active application.');
      const hostel = await tx.hostel.findUnique({ where: { id: data.hostel_id } });
      ensure(hostel && hostel.status === 'active', 404, 'Hostel not found.');
      if (data.room_id) {
        const room = await lockRoom(tx, data.room_id);
        ensure(room && room.hostelId === hostel.id, 404, 'Room not found.');
        ensure(room.status === 'available' && room.currentOccupancy < room.capacity, 422, 'The selected room is no longer available.');
      }
      return tx.accommodationApplication.create({
        data: {
          userId: user.id, hostelId: data.hostel_id, roomId: data.room_id ?? null,
          academicYear: data.academic_year, semester: data.semester,
          reason: data.reason ?? null, specialNeeds: data.special_needs ?? null,
          emergencyContact: data.emergency_contact ?? null, emergencyPhone: data.emergency_phone ?? null,
        },
        include: { hostel: true, room: true },
      });
    });
    await prisma.hostelNotification.create({
      data: {
        userId: user.id, title: 'Application received',
        message: 'Your accommodation application is now waiting for review.', type: 'info',
      },
    });
    return sendSuccess(res, application, 'Application submitted.', 201);
  }));

  router.get('/applications/:application', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.application, 'application');
    const application = await prisma.accommodationApplication.findUnique({
      where: { id },
      include: { ...listInclude, booking: true, hostel: true, room: true },
    });
    ensure(application, 404, 'Application not found.');
    assertApplicationAccess(req, application);
    return sendSuccess(res, application);
  }));

  router.patch('/applications/:application', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.application, 'application');
    const application = await prisma.accommodationApplication.findUnique({ where: { id } });
    ensure(application, 404, 'Application not found.');
    ensure(req.user.role === 'student' && application.userId === req.user.id, 403, 'Your account does not have permission to do this.');
    ensure(application.status === 'pending', 409, 'Only pending applications can be edited.');
    const data = validate(req.body, {
      reason: { type: 'string', nullable: true, max: 3000 },
      special_needs: { type: 'string', nullable: true, max: 2000 },
      emergency_contact: { type: 'string', nullable: true, max: 150 },
      emergency_phone: { type: 'string', nullable: true, max: 50 },
    });
    const update = {};
    for (const [source, target] of Object.entries({
      reason: 'reason', special_needs: 'specialNeeds',
      emergency_contact: 'emergencyContact', emergency_phone: 'emergencyPhone',
    })) {
      if (Object.prototype.hasOwnProperty.call(data, source)) update[target] = data[source];
    }
    return sendSuccess(res, await prisma.accommodationApplication.update({ where: { id }, data: update }), 'Application updated.');
  }));

  router.delete('/applications/:application', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.application, 'application');
    const application = await prisma.accommodationApplication.findUnique({ where: { id } });
    ensure(application, 404, 'Application not found.');
    ensure(req.user.role === 'admin' || (application.userId === req.user.id && application.status === 'pending'), 403, 'Your account does not have permission to do this.');
    await prisma.accommodationApplication.delete({ where: { id } });
    return sendSuccess(res, null, 'Application deleted.');
  }));

  router.patch('/applications/:application/decision', auth, asyncRoute(async (req, res) => {
    const admin = requireRole(req.user, 'admin');
    const id = safeId(req.params.application, 'application');
    const data = validate(req.body, {
      status: { required: true, type: 'enum', values: ['approved', 'rejected', 'waitlisted'] },
      room_id: { type: 'integer', nullable: true, min: 1 },
      admin_comments: { type: 'string', nullable: true, max: 2000 },
    });
    const result = await prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT "id" FROM "applications" WHERE "id" = ${id} FOR UPDATE`;
      const application = await tx.accommodationApplication.findUnique({ where: { id }, include: { booking: true } });
      ensure(application, 404, 'Application not found.');
      ensure(['pending', 'waitlisted'].includes(application.status), 409, 'This application has already been processed.');
      let room = null;
      if (data.status === 'approved') {
        const requestedRoom = data.room_id ?? application.roomId;
        if (requestedRoom) {
          room = await lockRoom(tx, requestedRoom);
          ensure(room && room.hostelId === application.hostelId, 404, 'Room not found.');
        } else {
          const candidate = await tx.room.findFirst({
            where: { hostelId: application.hostelId, status: 'available' },
            orderBy: { roomNumber: 'asc' },
          });
          room = candidate ? await lockRoom(tx, candidate.id) : null;
        }
        ensure(room, 422, 'There is no available room for this application.');
        ensure(room.status !== 'maintenance' && room.currentOccupancy < room.capacity, 422, 'The selected room is full or under maintenance.');
        if (application.booking) {
          await tx.booking.update({
            where: { id: application.booking.id },
            data: { userId: application.userId, roomId: room.id, academicYear: application.academicYear, semester: application.semester, status: 'confirmed' },
          });
        } else {
          await tx.booking.create({
            data: { applicationId: application.id, userId: application.userId, roomId: room.id, academicYear: application.academicYear, semester: application.semester, status: 'confirmed' },
          });
        }
        const oldAssignments = await tx.roomAssignment.findMany({
          where: {
            status: 'active',
            OR: [{ userId: application.userId }, { applicationId: application.id }],
          },
          select: { roomId: true },
        });
        await tx.roomAssignment.updateMany({
          where: {
            status: 'active',
            OR: [{ userId: application.userId }, { applicationId: application.id }],
          },
          data: { status: 'vacated', vacatedAt: new Date() },
        });
        await tx.roomAssignment.create({
          data: {
            userId: application.userId, roomId: room.id, hostelId: application.hostelId,
            applicationId: application.id, academicYear: application.academicYear,
            semester: application.semester, status: 'active',
          },
        });
        for (const oldAssignment of oldAssignments) {
          if (oldAssignment.roomId !== room.id) await syncOccupancy(tx, oldAssignment.roomId);
        }
        await tx.accommodationApplication.update({ where: { id }, data: { roomId: room.id } });
        await tx.hostelNotification.create({
          data: {
            userId: application.userId, title: 'Application approved',
            message: `Your application has been approved and room ${room.roomNumber} has been reserved.`,
            type: 'success',
          },
        });
      } else {
        if (application.booking && ['confirmed', 'checked_in'].includes(application.booking.status)) {
          await tx.booking.update({ where: { id: application.booking.id }, data: { status: 'cancelled' } });
          await syncOccupancy(tx, application.booking.roomId);
        }
        const oldAssignments = await tx.roomAssignment.findMany({
          where: { applicationId: application.id, status: 'active' },
          select: { roomId: true },
        });
        await tx.roomAssignment.updateMany({
          where: { applicationId: application.id, status: 'active' },
          data: { status: 'vacated', vacatedAt: new Date() },
        });
        for (const oldAssignment of oldAssignments) await syncOccupancy(tx, oldAssignment.roomId);
        await tx.hostelNotification.create({
          data: {
            userId: application.userId, title: 'Application update',
            message: `Your application status is now ${data.status}.`, type: 'warning',
          },
        });
      }
      await tx.accommodationApplication.update({
        where: { id },
        data: {
          status: data.status, adminComments: data.admin_comments ?? null,
          reviewedBy: admin.id, reviewedAt: new Date(),
        },
      });
      if (room) await syncOccupancy(tx, room.id);
      return tx.accommodationApplication.findUnique({
        where: { id }, include: { user: true, hostel: true, room: true, booking: true },
      });
    });
    return sendSuccess(res, result, 'Application decision saved.');
  }));

  return router;
}

function assertApplicationAccess(req, application) {
  const allowed = req.user.role === 'admin'
    || (req.user.role === 'student' && application.userId === req.user.id)
    || (req.user.role === 'manager' && req.managedHostelIds.includes(application.hostelId));
  ensure(allowed, 403, 'Your account does not have permission to do this.');
}

module.exports = { createApplicationRouter };
