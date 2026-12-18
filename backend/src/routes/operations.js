const express = require('express');
const { asyncRoute, ensure, sendSuccess } = require('../lib/errors');
const { validate, safeId } = require('../lib/validation');
const { requireRole } = require('../lib/policy');
const { syncOccupancy, lockRoom } = require('./catalog');

function createOperationsRouter(prisma, auth) {
  const router = express.Router();

  router.get('/bookings', auth, asyncRoute(async (req, res) => {
    const where = {};
    if (req.user.role === 'student') where.userId = req.user.id;
    else if (req.user.role === 'manager') where.room = { hostelId: { in: req.managedHostelIds } };
    else requireRole(req.user, 'admin');
    const bookings = await prisma.booking.findMany({
      where, include: {
        user: { select: { id: true, name: true, email: true } },
        room: { include: { hostel: true } },
        application: { select: { id: true, status: true } },
      }, orderBy: { createdAt: 'desc' }, take: 200,
    });
    return sendSuccess(res, bookings);
  }));

  router.get('/bookings/:booking', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.booking, 'booking');
    const booking = await prisma.booking.findUnique({
      where: { id },
      include: { user: { select: { id: true, name: true, email: true } }, room: { include: { hostel: true } }, application: true },
    });
    ensure(booking, 404, 'Booking not found.');
    assertScopedRecord(req, booking.userId, booking.room.hostelId);
    return sendSuccess(res, booking);
  }));

  router.post('/bookings', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const data = validate(req.body, {
      user_id: { required: true, type: 'integer', min: 1 },
      room_id: { required: true, type: 'integer', min: 1 },
      academic_year: { required: true, type: 'string', max: 20 },
      semester: { required: true, type: 'string', max: 20 },
      check_in_date: { type: 'date', nullable: true },
      check_out_date: { type: 'date', nullable: true },
    });
    ensure(
      !data.check_out_date || !data.check_in_date || data.check_out_date >= data.check_in_date,
      422,
      'The check out date must be after or equal to the check in date.',
      { check_out_date: ['The check out date must be after or equal to the check in date.'] },
    );
    ensure(await prisma.user.findUnique({ where: { id: data.user_id } }), 422, 'The given data was invalid.', {
      user_id: ['The selected user does not exist.'],
    });
    const booking = await prisma.$transaction(async (tx) => {
      const room = await lockRoom(tx, data.room_id);
      ensure(room, 422, 'The given data was invalid.', { room_id: ['The selected room does not exist.'] });
      ensure(room.status === 'available' && room.currentOccupancy < room.capacity, 422, 'The selected room is not available.');
      const created = await tx.booking.create({
        data: {
          userId: data.user_id, roomId: room.id, academicYear: data.academic_year,
          semester: data.semester, checkInDate: data.check_in_date ?? null,
          checkOutDate: data.check_out_date ?? null, status: 'confirmed',
        },
        include: { user: true, room: { include: { hostel: true } } },
      });
      await syncOccupancy(tx, room.id);
      return created;
    });
    return sendSuccess(res, booking, 'Booking created.', 201);
  }));

  router.patch('/bookings/:booking', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const id = safeId(req.params.booking, 'booking');
    const booking = await prisma.booking.findUnique({ where: { id } });
    ensure(booking, 404, 'Booking not found.');
    const data = validate(req.body, {
      room_id: { type: 'integer', nullable: true, min: 1 },
      check_in_date: { type: 'date', nullable: true },
      check_out_date: { type: 'date', nullable: true },
      status: { type: 'enum', values: ['pending', 'confirmed', 'checked_in', 'completed', 'cancelled', 'vacated'] },
    });
    const effectiveCheckIn = data.check_in_date ?? booking.checkInDate;
    const effectiveCheckOut = data.check_out_date ?? booking.checkOutDate;
    ensure(
      !effectiveCheckOut || !effectiveCheckIn || effectiveCheckOut >= effectiveCheckIn,
      422,
      'The check out date must be after or equal to the check in date.',
      { check_out_date: ['The check out date must be after or equal to the check in date.'] },
    );
    const updated = await prisma.$transaction(async (tx) => {
      const oldRoomId = booking.roomId;
      const newRoomId = data.room_id ?? oldRoomId;
      const roomIds = [...new Set([oldRoomId, newRoomId])].sort((a, b) => a - b);
      for (const roomId of roomIds) await lockRoom(tx, roomId);
      const room = await tx.room.findUnique({ where: { id: newRoomId } });
      ensure(room, 404, 'Room not found.');
      const wasOccupying = ['confirmed', 'checked_in'].includes(booking.status);
      const newStatus = data.status ?? booking.status;
      const willOccupy = ['confirmed', 'checked_in'].includes(newStatus);
      if (willOccupy && (!wasOccupying || newRoomId !== oldRoomId)) {
        ensure(room.status !== 'maintenance' && room.currentOccupancy < room.capacity, 422, 'The new room has no available spaces.');
      }
      const result = await tx.booking.update({
        where: { id },
        data: {
          ...(data.room_id !== undefined ? { roomId: data.room_id } : {}),
          ...(data.status !== undefined ? { status: data.status } : {}),
          ...(data.check_in_date !== undefined ? { checkInDate: data.check_in_date } : {}),
          ...(data.check_out_date !== undefined ? { checkOutDate: data.check_out_date } : {}),
        },
      });
      if (booking.applicationId) {
        await tx.accommodationApplication.update({ where: { id: booking.applicationId }, data: { roomId: newRoomId } });
      }
      await syncOccupancy(tx, oldRoomId);
      if (newRoomId !== oldRoomId) await syncOccupancy(tx, newRoomId);
      return tx.booking.findUnique({ where: { id: result.id }, include: { user: true, room: { include: { hostel: true } } } });
    });
    return sendSuccess(res, updated, 'Booking updated.');
  }));

  router.delete('/bookings/:booking', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const id = safeId(req.params.booking, 'booking');
    await prisma.$transaction(async (tx) => {
      const booking = await tx.booking.findUnique({ where: { id } });
      ensure(booking, 404, 'Booking not found.');
      await lockRoom(tx, booking.roomId);
      if (booking.applicationId) {
        await tx.accommodationApplication.update({ where: { id: booking.applicationId }, data: { status: 'cancelled' } });
        await tx.roomAssignment.updateMany({
          where: { applicationId: booking.applicationId, status: 'active' },
          data: { status: 'vacated', vacatedAt: new Date() },
        });
      }
      await tx.booking.delete({ where: { id } });
      await syncOccupancy(tx, booking.roomId);
    });
    return sendSuccess(res, null, 'Booking deleted.');
  }));

  router.get('/payments', auth, asyncRoute(async (req, res) => {
    const where = {};
    if (req.user.role === 'student') where.userId = req.user.id;
    else if (req.user.role === 'manager') where.hostelId = { in: req.managedHostelIds };
    else requireRole(req.user, 'admin');
    return sendSuccess(res, await prisma.payment.findMany({
      where, include: {
        user: { select: { id: true, name: true, email: true } },
        booking: { include: { room: { include: { hostel: true } } } },
        hostel: { select: { id: true, name: true } },
        room: { select: { id: true, roomNumber: true } },
        verifier: { select: { id: true, name: true } },
      }, orderBy: { createdAt: 'desc' }, take: 200,
    }));
  }));

  router.get('/payments/:payment', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.payment, 'payment');
    const payment = await prisma.payment.findUnique({
      where: { id }, include: {
        user: true, booking: { include: { room: { include: { hostel: true } } } },
        hostel: true, room: true, verifier: true,
      },
    });
    ensure(payment, 404, 'Payment not found.');
    ensure(req.user.role === 'admin'
      || (req.user.role === 'student' && payment.userId === req.user.id)
      || (req.user.role === 'manager' && req.managedHostelIds.includes(payment.hostelId)),
    403, 'Your account does not have permission to do this.');
    return sendSuccess(res, payment);
  }));

  router.post('/payments', auth, asyncRoute(async (req, res) => {
    ensure(['student', 'admin'].includes(req.user.role), 403, 'Your account does not have permission to do this.');
    const data = validate(req.body, {
      booking_id: { type: 'integer', min: 1 },
      hostel_id: { type: 'integer', min: 1 },
      room_id: { type: 'integer', nullable: true, min: 1 },
      user_id: { type: 'integer', min: 1 },
      amount: { required: true, type: 'number', greaterThanZero: true },
      payment_method: { required: true, type: 'string', max: 50 },
      transaction_ref: { required: true, type: 'string', max: 100 },
      academic_year: { required: true, type: 'string', max: 20 },
      semester: { required: true, type: 'string', max: 20 },
      payment_date: { required: true, type: 'date' },
      notes: { type: 'string', nullable: true, max: 1000 },
    });
    ensure(!(await prisma.payment.findUnique({ where: { transactionRef: data.transaction_ref } })), 422, 'The given data was invalid.', {
      transaction_ref: ['The transaction ref has already been taken.'],
    });
    ensure(data.booking_id || data.hostel_id, 422, 'Specify a booking or hostel for this payment.', {
      booking_id: ['A booking or hostel is required.'],
    });
    const booking = data.booking_id
      ? await prisma.booking.findUnique({ where: { id: data.booking_id }, include: { room: true } })
      : null;
    ensure(!data.booking_id || booking, 422, 'The given data was invalid.', {
      booking_id: ['The selected booking does not exist.'],
    });
    if (booking && data.hostel_id) {
      ensure(data.hostel_id === booking.room.hostelId, 422, 'The selected hostel does not match the booking.');
    }
    if (data.room_id) {
      const room = await prisma.room.findUnique({ where: { id: data.room_id } });
      ensure(room && (!data.hostel_id || room.hostelId === data.hostel_id)
        && (!booking || room.id === booking.roomId), 422, 'The selected room does not match this payment.');
      data.hostel_id = room.hostelId;
    }
    const hostelId = booking ? booking.room.hostelId : data.hostel_id;
    const roomId = booking ? booking.roomId : data.room_id ?? null;
    const userId = booking ? booking.userId : req.user.role === 'student' ? req.user.id : data.user_id;
    ensure(hostelId && userId, 422, 'A student and hostel are required for this payment.');
    ensure(await prisma.hostel.findUnique({ where: { id: hostelId } }), 422, 'The selected hostel does not exist.', {
      hostel_id: ['The selected hostel does not exist.'],
    });
    if (req.user.role === 'admin') {
      ensure(await prisma.user.findUnique({ where: { id: userId } }), 422, 'The selected student does not exist.', {
        user_id: ['The selected student does not exist.'],
      });
    } else {
      ensure(userId === req.user.id, 403, 'Your account does not have permission to do this.');
    }
    const payment = await prisma.payment.create({
      data: {
        userId, bookingId: booking ? booking.id : null, hostelId, roomId, amount: data.amount,
        paymentMethod: data.payment_method, transactionRef: data.transaction_ref,
        academicYear: data.academic_year, semester: data.semester,
        paymentDate: data.payment_date, notes: data.notes ?? null, status: 'pending',
      },
    });
    await prisma.hostelNotification.create({
      data: {
        userId, title: 'Payment received',
        message: `Your payment reference ${payment.transactionRef} is waiting for verification.`, type: 'info',
      },
    });
    return sendSuccess(res, payment, 'Payment recorded and awaiting verification.', 201);
  }));

  router.patch('/payments/:payment', auth, asyncRoute(async (req, res) => {
    const admin = requireRole(req.user, 'admin');
    const id = safeId(req.params.payment, 'payment');
    const payment = await prisma.payment.findUnique({ where: { id } });
    ensure(payment, 404, 'Payment not found.');
    const data = validate(req.body, {
      status: { type: 'enum', values: ['pending', 'verified', 'rejected'] },
      notes: { type: 'string', nullable: true, max: 1000 },
    });
    const update = {};
    if (data.status !== undefined) {
      update.status = data.status;
      if (['verified', 'rejected'].includes(data.status)) {
        update.verifiedBy = admin.id;
        update.verifiedAt = new Date();
      }
    }
    if (data.notes !== undefined) update.notes = data.notes;
    const result = await prisma.payment.update({ where: { id }, data: update });
    if (data.status !== undefined) {
      await prisma.hostelNotification.create({
        data: {
          userId: payment.userId, title: 'Payment status updated',
          message: `Payment ${payment.transactionRef} is ${data.status}.`,
          type: data.status === 'verified' ? 'success' : 'warning',
        },
      });
    }
    return sendSuccess(res, result, 'Payment updated.');
  }));

  router.delete('/payments/:payment', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const id = safeId(req.params.payment, 'payment');
    const payment = await prisma.payment.findUnique({ where: { id } });
    ensure(payment, 404, 'Payment not found.');
    ensure(payment.status !== 'verified', 409, 'Verified payments cannot be deleted.');
    await prisma.payment.delete({ where: { id } });
    return sendSuccess(res, null, 'Payment deleted.');
  }));

  router.get('/students', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const students = await prisma.user.findMany({
      where: { role: 'student' }, include: { _count: { select: { applications: true, bookings: true } } },
      orderBy: { name: 'asc' }, take: 500,
    });
    return sendSuccess(res, students);
  }));

  router.patch('/students/:user', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const id = safeId(req.params.user, 'user');
    const student = await prisma.user.findUnique({ where: { id } });
    ensure(student && student.role === 'student', 404, 'Student not found.');
    const data = validate(req.body, {
      name: { type: 'string', max: 150 },
      phone: { type: 'string', nullable: true, max: 30 },
      status: { type: 'enum', values: ['active', 'suspended'] },
      course: { type: 'string', nullable: true, max: 150 },
      department: { type: 'string', nullable: true, max: 150 },
      year_of_study: { type: 'integer', min: 1, max: 12 },
    });
    const update = {};
    for (const [source, target] of Object.entries({
      name: 'name', phone: 'phone', status: 'status', course: 'course',
      department: 'department', year_of_study: 'yearOfStudy',
    })) {
      if (Object.prototype.hasOwnProperty.call(data, source)) update[target] = data[source];
    }
    return sendSuccess(res, await prisma.user.update({ where: { id }, data: update }), 'Student account updated.');
  }));

  router.delete('/students/:user', auth, asyncRoute(async (req, res) => {
    requireRole(req.user, 'admin');
    const id = safeId(req.params.user, 'user');
    const student = await prisma.user.findUnique({ where: { id } });
    ensure(student && student.role === 'student', 404, 'Student not found.');
    ensure(!(await prisma.booking.count({ where: { userId: id } })), 409, 'A student with booking history cannot be deleted. Suspend the account instead.');
    await prisma.user.delete({ where: { id } });
    return sendSuccess(res, null, 'Student account deleted.');
  }));

  router.get('/notifications', auth, asyncRoute(async (req, res) => {
    const notifications = await prisma.hostelNotification.findMany({
      where: { OR: [{ userId: req.user.id }, { isBroadcast: true }] },
      orderBy: { createdAt: 'desc' }, take: 100,
    });
    return sendSuccess(res, notifications);
  }));

  router.post('/notifications', auth, asyncRoute(async (req, res) => {
    const admin = requireRole(req.user, 'admin');
    const data = validate(req.body, {
      user_id: { type: 'integer', min: 1 },
      title: { required: true, type: 'string', max: 200 },
      message: { required: true, type: 'string', max: 5000 },
      type: { type: 'enum', values: ['info', 'success', 'warning', 'danger'] },
      is_broadcast: { type: 'boolean' },
      action_url: { type: 'string', nullable: true, max: 255 },
    });
    const broadcast = Boolean(data.is_broadcast);
    ensure(broadcast || data.user_id, 422, 'Select a student or enable broadcast delivery.');
    if (data.user_id) ensure(await prisma.user.findUnique({ where: { id: data.user_id } }), 422, 'The selected user does not exist.');
    const notification = await prisma.hostelNotification.create({
      data: {
        userId: broadcast ? null : data.user_id,
        adminId: admin.id, title: data.title, message: data.message,
        type: data.type ?? 'info', isBroadcast: broadcast, actionUrl: data.action_url ?? null,
      },
    });
    return sendSuccess(res, notification, 'Notification sent.', 201);
  }));

  router.patch('/notifications/:notification/read', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.notification, 'notification');
    const notification = await prisma.hostelNotification.findUnique({ where: { id } });
    ensure(notification, 404, 'Notification not found.');
    ensure(notification.userId === req.user.id || notification.isBroadcast, 403, 'Your account does not have permission to do this.');
    return sendSuccess(res, await prisma.hostelNotification.update({
      where: { id }, data: { isRead: true, readAt: new Date() },
    }), 'Notification marked as read.');
  }));

  router.get('/complaints', auth, asyncRoute(async (req, res) => {
    const where = {};
    if (req.user.role === 'student') where.userId = req.user.id;
    else if (req.user.role === 'manager') where.hostelId = { in: req.managedHostelIds };
    else requireRole(req.user, 'admin');
    const rows = await prisma.complaint.findMany({
      where, include: {
        user: { select: { id: true, name: true, email: true } },
        hostel: { select: { id: true, name: true } },
        room: { select: { id: true, roomNumber: true } },
      },
      orderBy: { createdAt: 'desc' }, take: 200,
    });
    return sendSuccess(res, rows);
  }));

  router.post('/complaints', auth, asyncRoute(async (req, res) => {
    const user = requireRole(req.user, 'student');
    const data = validate(req.body, {
      hostel_id: { required: true, type: 'integer', min: 1 },
      room_id: { type: 'integer', nullable: true, min: 1 },
      category: { required: true, type: 'string', max: 50 },
      title: { required: true, type: 'string', max: 200 },
      description: { required: true, type: 'string', max: 5000 },
      priority: { type: 'enum', values: ['low', 'medium', 'high'] },
    });
    const hostel = await prisma.hostel.findUnique({ where: { id: data.hostel_id } });
    ensure(hostel, 422, 'The given data was invalid.', { hostel_id: ['The selected hostel does not exist.'] });
    if (data.room_id) {
      const room = await prisma.room.findUnique({ where: { id: data.room_id } });
      ensure(room && room.hostelId === data.hostel_id, 422, 'The given data was invalid.', {
        room_id: ['The selected room does not belong to this hostel.'],
      });
    }
    const complaint = await prisma.complaint.create({
      data: {
        userId: user.id, hostelId: data.hostel_id, roomId: data.room_id ?? null,
        category: data.category, title: data.title, description: data.description,
        priority: data.priority ?? 'medium', status: 'pending',
      },
    });
    await prisma.hostelNotification.create({
      data: {
        userId: user.id, title: `Maintenance Ticket Logged (#${complaint.id})`,
        message: `Your maintenance request '${complaint.title}' has been submitted to hostel management. Our facilities team will review it shortly.`,
        type: 'info', actionUrl: '/complaints',
      },
    });
    return sendSuccess(res, complaint, 'Maintenance request submitted.', 201);
  }));

  router.patch('/complaints/:complaint', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.complaint, 'complaint');
    const complaint = await prisma.complaint.findUnique({ where: { id } });
    ensure(complaint, 404, 'Complaint not found.');
    let update;
    if (req.user.role === 'student') {
      ensure(complaint.userId === req.user.id && complaint.status === 'pending', 403, 'Your account does not have permission to do this.');
      const data = validate(req.body, {
        title: { type: 'string', max: 200 },
        description: { type: 'string', max: 5000 },
      });
      update = data;
    } else {
      ensure(req.user.role === 'admin'
        || (req.user.role === 'manager' && req.managedHostelIds.includes(complaint.hostelId)),
      403, 'Your account does not have permission to do this.');
      const data = validate(req.body, {
        status: { type: 'enum', values: ['pending', 'in_progress', 'resolved', 'rejected'] },
        admin_remarks: { type: 'string', nullable: true, max: 2000 },
      });
      update = {};
      if (data.status !== undefined) update.status = data.status;
      if (data.admin_remarks !== undefined) update.adminRemarks = data.admin_remarks;
      if (data.status === 'resolved') {
        update.resolvedBy = req.user.id;
        update.resolvedAt = new Date();
      }
    }
    const result = await prisma.complaint.update({ where: { id }, data: update });
    if (req.user.role !== 'student' && data.status !== undefined) {
      await prisma.hostelNotification.create({
        data: {
          userId: complaint.userId, adminId: req.user.id,
          title: `Your ticket #${complaint.id} has been updated`,
          message: `Your ticket '${complaint.title}' has been updated to ${data.status}.`,
          type: data.status === 'resolved' ? 'success' : 'info', actionUrl: '/complaints',
        },
      });
    }
    return sendSuccess(res, result, 'Request updated.');
  }));

  router.get('/vacate-requests', auth, asyncRoute(async (req, res) => {
    const where = {};
    if (req.user.role === 'student') where.userId = req.user.id;
    else if (req.user.role === 'manager') {
      where.OR = [
        { booking: { room: { hostelId: { in: req.managedHostelIds } } } },
        { assignment: { hostelId: { in: req.managedHostelIds } } },
      ];
    } else requireRole(req.user, 'admin');
    const rows = await prisma.vacateRequest.findMany({
      where,
      include: {
        user: { select: { name: true, email: true } },
        booking: { include: { room: { include: { hostel: { select: { name: true } } } } } },
        assignment: { include: { room: true, hostel: { select: { name: true } } } },
      },
      orderBy: { createdAt: 'desc' }, take: 200,
    });
    const result = rows.map((row) => {
      const room = row.booking ? row.booking.room : row.assignment && row.assignment.room;
      const hostelName = row.booking ? row.booking.room.hostel.name : row.assignment && row.assignment.hostel.name;
      const { user, booking, assignment, ...values } = row;
      return { ...values, userName: user.name, userEmail: user.email, roomNumber: room && room.roomNumber, hostelName };
    });
    return sendSuccess(res, result);
  }));

  router.post('/vacate-requests', auth, asyncRoute(async (req, res) => {
    const user = requireRole(req.user, 'student');
    const data = validate(req.body, {
      booking_id: { type: 'integer', min: 1 },
      assignment_id: { type: 'integer', min: 1 },
      vacate_date: { required: true, type: 'date' },
      reason: { required: true, type: 'string', max: 2000 },
    });
    ensure(Boolean(data.booking_id) !== Boolean(data.assignment_id), 422, 'Specify either a booking or an active room assignment.');
    let booking = null;
    let assignment = null;
    if (data.booking_id) {
      booking = await prisma.booking.findUnique({ where: { id: data.booking_id } });
      ensure(booking && booking.userId === user.id && ['confirmed', 'checked_in'].includes(booking.status), 403, 'Your account does not have permission to do this.');
      ensure(!(await prisma.vacateRequest.count({ where: { bookingId: booking.id, status: 'pending' } })), 409, 'A vacate request is already pending for this booking.');
    } else {
      assignment = await prisma.roomAssignment.findUnique({ where: { id: data.assignment_id } });
      ensure(assignment && assignment.userId === user.id && assignment.status === 'active', 403, 'Your account does not have permission to do this.');
      ensure(!(await prisma.vacateRequest.count({ where: { assignmentId: assignment.id, status: 'pending' } })), 409, 'A vacate request is already pending for this assignment.');
    }
    const request = await prisma.vacateRequest.create({
      data: {
        userId: user.id, bookingId: booking ? booking.id : null,
        assignmentId: assignment ? assignment.id : null,
        vacateDate: data.vacate_date, reason: data.reason, status: 'pending',
      },
    });
    await prisma.hostelNotification.create({
      data: {
        userId: user.id, title: 'Vacate Request Submitted',
        message: `Your request to vacate room by ${data.vacate_date.toISOString().slice(0, 10)} has been submitted for admin processing.`,
        type: 'info', actionUrl: '/my-room.jsp',
      },
    });
    return sendSuccess(res, request, 'Vacate request submitted.', 201);
  }));

  router.patch('/vacate-requests/:vacateRequest', auth, asyncRoute(async (req, res) => {
    const id = safeId(req.params.vacateRequest, 'vacate request');
    const request = await prisma.vacateRequest.findUnique({
      where: { id }, include: { booking: { include: { room: true } }, assignment: { include: { room: true } } },
    });
    ensure(request, 404, 'Vacate request not found.');
    const hostelId = request.booking ? request.booking.room.hostelId : request.assignment && request.assignment.hostelId;
    ensure(req.user.role === 'admin'
      || (req.user.role === 'manager' && req.managedHostelIds.includes(hostelId)),
    403, 'Your account does not have permission to do this.');
    const data = validate(req.body, {
      status: { required: true, type: 'enum', values: ['approved', 'rejected'] },
      admin_remarks: { type: 'string', nullable: true, max: 2000 },
    });
    const updated = await prisma.$transaction(async (tx) => {
      const result = await tx.vacateRequest.update({
        where: { id },
        data: {
          status: data.status, adminRemarks: data.admin_remarks ?? null,
          reviewedBy: req.user.id, reviewedAt: new Date(),
        },
      });
      if (data.status === 'approved') {
        if (request.booking) {
          await lockRoom(tx, request.booking.roomId);
          await tx.booking.update({ where: { id: request.booking.id }, data: { status: 'vacated' } });
          if (request.booking.applicationId) {
            await tx.accommodationApplication.update({ where: { id: request.booking.applicationId }, data: { status: 'cancelled' } });
            await tx.roomAssignment.updateMany({
              where: { applicationId: request.booking.applicationId, status: 'active' },
              data: { status: 'vacated', vacatedAt: new Date() },
            });
          }
          await syncOccupancy(tx, request.booking.roomId);
        }
        if (request.assignment) {
          await lockRoom(tx, request.assignment.roomId);
          await tx.roomAssignment.update({ where: { id: request.assignment.id }, data: { status: 'vacated', vacatedAt: new Date() } });
          if (request.assignment.applicationId) {
            await tx.booking.updateMany({
              where: { applicationId: request.assignment.applicationId, status: { in: ['confirmed', 'checked_in'] } },
              data: { status: 'vacated' },
            });
          }
          await syncOccupancy(tx, request.assignment.roomId);
        }
      }
      await tx.hostelNotification.create({
        data: {
          userId: request.userId, adminId: req.user.id,
          title: data.status === 'approved' ? 'Vacate Request Approved' : 'Vacate Request Rejected',
          message: data.status === 'approved'
            ? `Your vacate request has been approved.${data.admin_remarks ? ` Remarks: ${data.admin_remarks}` : ''}`
            : `Your vacate request could not be approved.${data.admin_remarks ? ` Reason: ${data.admin_remarks}` : ''}`,
          type: data.status === 'approved' ? 'success' : 'warning',
          actionUrl: '/my-room.jsp',
        },
      });
      return result;
    });
    return sendSuccess(res, updated, 'Vacate request reviewed.');
  }));

  return router;
}

function assertScopedRecord(req, ownerId, hostelId) {
  const allowed = req.user.role === 'admin'
    || (req.user.role === 'student' && ownerId === req.user.id)
    || (req.user.role === 'manager' && req.managedHostelIds.includes(hostelId));
  ensure(allowed, 403, 'Your account does not have permission to do this.');
}

module.exports = { createOperationsRouter, assertScopedRecord };
