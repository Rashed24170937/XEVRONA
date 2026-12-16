import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { prisma } from '../lib/prisma';

test('Staff order permissions persist independently in PostgreSQL', async () => {
  const email = `mobile-permission-${randomUUID()}@xevrona-ci.invalid`;

  try {
    const created = await prisma.staff.create({
      data: { email, name: 'Mobile Permission CI Test' },
      select: {
        id: true,
        role: true,
        canReadOrders: true,
        canManageOrders: true,
        canReadProducts: true,
        canManageInventory: true,
      },
    });

    assert.equal(created.role, 'ADMIN');
    assert.equal(created.canReadOrders, false);
    assert.equal(created.canManageOrders, false);
    assert.equal(created.canReadProducts, false);
    assert.equal(created.canManageInventory, false);

    const readOnly = await prisma.staff.update({
      where: { id: created.id },
      data: { canReadOrders: true },
      select: { canReadOrders: true, canManageOrders: true, canReadProducts: true },
    });
    assert.deepEqual(readOnly, {
      canReadOrders: true,
      canManageOrders: false,
      canReadProducts: false,
    });

    const manager = await prisma.staff.update({
      where: { id: created.id },
      data: { canManageOrders: true },
      select: { canReadOrders: true, canManageOrders: true, canManageInventory: true },
    });
    assert.deepEqual(manager, {
      canReadOrders: true,
      canManageOrders: true,
      canManageInventory: false,
    });
  } finally {
    await prisma.staff.deleteMany({ where: { email } });
    await prisma.$disconnect();
  }
});
