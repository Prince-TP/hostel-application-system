const express = require('express');
const bcrypt = require('bcryptjs');
const { asyncRoute, ensure, sendSuccess } = require('../lib/errors');
const { validate } = require('../lib/validation');
const { createRateLimit } = require('../middleware/rate-limit');
const { verifyPassword, issueToken } = require('../services/auth.service');

const publicUserInclude = { managedHostels: { select: { hostel: { select: { id: true, name: true } } } } };

function createAuthRouter(prisma, auth) {
  const router = express.Router();
  const loginLimiter = createRateLimit({ limit: 10, windowMs: 60_000 });

  router.post('/auth/register', loginLimiter, asyncRoute(async (req, res) => {
    const data = validate(req.body, {
      name: { required: true, type: 'string', max: 150 },
      email: { required: true, type: 'string', email: true, max: 150 },
      password: { required: true, type: 'string', min: 8, confirmed: true },
      phone: { type: 'string', nullable: true, max: 30 },
      gender: { type: 'string', nullable: true, max: 20 },
      course: { type: 'string', nullable: true, max: 150 },
      department: { type: 'string', nullable: true, max: 150 },
      year_of_study: { type: 'integer', min: 1, max: 12 },
      registration_number: { type: 'string', nullable: true, max: 80 },
      nationality: { type: 'string', nullable: true, max: 100 },
    });
    const email = data.email.toLowerCase();
    ensure(!(await prisma.user.findUnique({ where: { email } })), 422, 'The given data was invalid.', {
      email: ['The email has already been taken.'],
    });
    if (data.registration_number) {
      ensure(!(await prisma.user.findUnique({ where: { registrationNumber: data.registration_number } })), 422, 'The given data was invalid.', {
        registration_number: ['The registration number has already been taken.'],
      });
    }

    const user = await prisma.$transaction(async (tx) => {
      const created = await tx.user.create({
        data: {
          name: data.name,
          email,
          password: await bcrypt.hash(data.password, 12),
          role: 'student',
          status: 'active',
          phone: data.phone ?? null,
          gender: data.gender ?? null,
          course: data.course ?? null,
          department: data.department ?? null,
          yearOfStudy: data.year_of_study ?? null,
          registrationNumber: data.registration_number ?? null,
          nationality: data.nationality ?? null,
        },
        include: publicUserInclude,
      });
      await tx.hostelNotification.create({
        data: {
          userId: created.id,
          title: 'Welcome to Smart Hostel',
          message: 'Your account is ready. Browse available rooms and submit an accommodation application.',
          type: 'success',
        },
      });
      return created;
    });
    const token = await issueToken(prisma, user.id);
    return sendSuccess(res, { user, token }, 'Account created successfully.', 201);
  }));

  router.post('/auth/login', loginLimiter, asyncRoute(async (req, res) => {
    const data = validate(req.body, {
      email: { required: true, type: 'string', email: true },
      password: { required: true, type: 'string' },
    });
    const user = await prisma.user.findUnique({ where: { email: data.email.toLowerCase() }, include: publicUserInclude });
    const checked = user ? await verifyPassword(data.password, user.password) : { valid: false, legacy: false };
    if (!user || !checked.valid) {
      return res.status(401).json({ success: false, message: 'The email or password is incorrect.' });
    }
    if (user.status !== 'active') {
      return res.status(403).json({ success: false, message: 'This account is suspended. Contact the hostel administrator.' });
    }
    if (checked.legacy) {
      await prisma.user.update({
        where: { id: user.id },
        data: { password: await bcrypt.hash(data.password, 12) },
      });
    }
    await prisma.user.update({ where: { id: user.id }, data: { lastLoginAt: new Date() } });
    const token = await issueToken(prisma, user.id);
    return sendSuccess(res, { user, token }, 'Welcome back.');
  }));

  router.post('/auth/logout', auth, asyncRoute(async (req, res) => {
    await prisma.authToken.delete({ where: { id: req.authTokenId } });
    return sendSuccess(res, null, 'You have been signed out.');
  }));

  router.get('/auth/me', auth, asyncRoute(async (req, res) => {
    const user = await prisma.user.findUnique({ where: { id: req.user.id }, include: publicUserInclude });
    return sendSuccess(res, user);
  }));
  router.get('/profile', auth, asyncRoute(async (req, res) => {
    const user = await prisma.user.findUnique({ where: { id: req.user.id }, include: publicUserInclude });
    return sendSuccess(res, user);
  }));

  router.patch('/profile', auth, asyncRoute(async (req, res) => {
    const data = validate(req.body, {
      name: { type: 'string', max: 150 },
      email: { type: 'string', email: true, max: 150 },
      phone: { type: 'string', nullable: true, max: 30 },
      gender: { type: 'string', nullable: true, max: 20 },
      course: { type: 'string', nullable: true, max: 150 },
      department: { type: 'string', nullable: true, max: 150 },
      year_of_study: { type: 'integer', min: 1, max: 12 },
      registration_number: { type: 'string', nullable: true, max: 80 },
      date_of_birth: { type: 'date', nullable: true },
      nationality: { type: 'string', nullable: true, max: 100 },
      password: { type: 'string', min: 8, confirmed: true },
    });
    const update = {};
    for (const [source, target] of Object.entries({
      name: 'name', email: 'email', phone: 'phone', gender: 'gender', course: 'course',
      department: 'department', year_of_study: 'yearOfStudy',
      registration_number: 'registrationNumber', date_of_birth: 'dateOfBirth',
      nationality: 'nationality',
    })) {
      if (Object.prototype.hasOwnProperty.call(data, source)) update[target] = source === 'email' ? data[source].toLowerCase() : data[source];
    }
    if (data.password) update.password = await bcrypt.hash(data.password, 12);
    const user = await prisma.user.update({
      where: { id: req.user.id },
      data: update,
      include: publicUserInclude,
    });
    return sendSuccess(res, user, 'Profile updated.');
  }));

  router.get('/dashboard', auth, asyncRoute(async (req, res) => {
    const user = req.user;
    if (user.role === 'student') {
      const [availableCandidates, applications, bookings, payments, unreadNotifications] = await Promise.all([
        prisma.room.findMany({
          where: { status: 'available' },
          select: { currentOccupancy: true, capacity: true },
        }),
        prisma.accommodationApplication.findMany({
          where: { userId: user.id },
          include: { hostel: { select: { id: true, name: true } }, room: { select: { id: true, roomNumber: true, type: true, pricePerSemester: true } } },
          orderBy: { appliedAt: 'desc' },
        }),
        prisma.booking.findMany({
          where: { userId: user.id },
          include: { room: { include: { hostel: true } } },
          orderBy: { createdAt: 'desc' },
        }),
        prisma.payment.findMany({ where: { userId: user.id }, orderBy: { createdAt: 'desc' }, take: 8 }),
        prisma.hostelNotification.count({ where: { userId: user.id, isRead: false } }),
      ]);
      const availableRooms = availableCandidates.filter((room) => room.currentOccupancy < room.capacity).length;
      return sendSuccess(res, {
        role: 'student',
        available_rooms: availableRooms,
        applications,
        bookings,
        payments,
        unread_notifications: unreadNotifications,
      });
    }

    const assigned = user.role === 'admin' ? null : req.managedHostelIds;
    const roomWhere = assigned ? { hostelId: { in: assigned } } : {};
    const applicationWhere = assigned ? { hostelId: { in: assigned } } : {};
    const paymentWhere = assigned ? { hostelId: { in: assigned } } : {};
    const studentWhere = assigned ? { role: 'student', bookings: { some: { room: { hostelId: { in: assigned } } } } } : { role: 'student' };
    const [totalStudents, totalHostels, totalRooms, availableRooms, occupiedRooms, pendingApplications, approvedApplications, recentApplications, recentPayments] = await Promise.all([
      prisma.user.count({ where: studentWhere }),
      prisma.hostel.count({ where: assigned ? { id: { in: assigned } } : {} }),
      prisma.room.count({ where: roomWhere }),
      prisma.room.count({ where: { ...roomWhere, status: 'available' } }),
      prisma.room.count({ where: { ...roomWhere, currentOccupancy: { gt: 0 } } }),
      prisma.accommodationApplication.count({ where: { ...applicationWhere, status: 'pending' } }),
      prisma.accommodationApplication.count({ where: { ...applicationWhere, status: 'approved' } }),
      prisma.accommodationApplication.findMany({
        where: applicationWhere, include: {
          user: { select: { id: true, name: true, email: true } },
          hostel: { select: { id: true, name: true } },
          room: { select: { id: true, roomNumber: true } },
        }, orderBy: { appliedAt: 'desc' }, take: 8,
      }),
      prisma.payment.findMany({
        where: paymentWhere, include: {
          user: { select: { id: true, name: true } },
          booking: { include: { room: { include: { hostel: true } } } },
          hostel: { select: { id: true, name: true } },
          room: { select: { id: true, roomNumber: true } },
        }, orderBy: { createdAt: 'desc' }, take: 6,
      }),
    ]);
    return sendSuccess(res, {
      role: user.role,
      total_students: totalStudents,
      total_hostels: totalHostels,
      total_rooms: totalRooms,
      available_rooms: availableRooms,
      occupied_rooms: occupiedRooms,
      pending_applications: pendingApplications,
      approved_applications: approvedApplications,
      recent_applications: recentApplications,
      recent_payments: recentPayments,
    });
  }));

  return router;
}

module.exports = { createAuthRouter };
