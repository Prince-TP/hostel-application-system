const { PrismaClient } = require('@prisma/client');
const bcrypt = require('bcryptjs');

const prisma = new PrismaClient();

async function main() {
  const adminName = process.env.BOOTSTRAP_ADMIN_NAME?.trim();
  const adminEmail = process.env.BOOTSTRAP_ADMIN_EMAIL?.trim().toLowerCase();
  const adminPassword = process.env.BOOTSTRAP_ADMIN_PASSWORD;

  if (adminName || adminEmail || adminPassword) {
    if (!adminName || !adminEmail || !adminPassword || adminPassword.length < 12) {
      throw new Error('Set all BOOTSTRAP_ADMIN_* values and use a password of at least 12 characters.');
    }
    const existingAdmin = await prisma.user.findUnique({ where: { email: adminEmail } });
    if (existingAdmin && existingAdmin.role !== 'admin') {
      throw new Error('The bootstrap admin email is already used by a non-admin account.');
    }
    if (!existingAdmin) {
      await prisma.user.create({
        data: {
          name: adminName,
          email: adminEmail,
          password: await bcrypt.hash(adminPassword, 12),
          role: 'admin',
          status: 'active',
        },
      });
      console.log('Bootstrap administrator created.');
    }
  }

  const hostel = await prisma.hostel.findFirst({
    where: { name: 'Campus Residence', location: 'Main campus' },
  }) || await prisma.hostel.create({
    data: {
      name: 'Campus Residence',
      type: 'mixed',
      location: 'Main campus',
      description: 'Starter hostel record for local development.',
      status: 'active',
      amenities: ['Wi-Fi', 'Study area'],
      totalCapacity: 6,
    },
  });
  for (const room of [
    { roomNumber: 'A-101', type: 'single', capacity: 1, pricePerSemester: 250000 },
    { roomNumber: 'A-102', type: 'double', capacity: 2, pricePerSemester: 180000 },
    { roomNumber: 'A-103', type: 'triple', capacity: 3, pricePerSemester: 140000 },
  ]) {
    await prisma.room.upsert({
      where: { hostelId_roomNumber: { hostelId: hostel.id, roomNumber: room.roomNumber } },
      update: {},
      create: { hostelId: hostel.id, ...room, status: 'available', amenities: [] },
    });
  }
  console.log('Starter hostel and rooms are ready. No user or administrator credentials were created.');
}

main()
  .catch((error) => {
    console.error(error.message || 'Database seed failed.');
    process.exitCode = 1;
  })
  .finally(async () => prisma.$disconnect());
