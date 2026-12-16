import { NextResponse } from 'next/server';
import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getStaff } from '@/lib/auth';
import { audit } from '@/lib/audit';
import { OrderError, setOrderStatus } from '@/lib/orders';
import { canManageStaffOrders, canReadStaffOrders } from '@/lib/mobile-staff-permissions';

export const dynamic = 'force-dynamic';

const orderStatus = z.enum([
  'PENDING',
  'CONFIRMED',
  'PROCESSING',
  'SHIPPED',
  'DELIVERED',
  'CANCELLED',
  'RETURNED',
]);

const updateSchema = z.object({
  id: z.string().trim().min(1).max(128),
  status: orderStatus.optional(),
  courier: z.string().trim().max(80).optional(),
  trackingCode: z.string().trim().max(120).optional(),
  adminNote: z.string().trim().max(2000).optional(),
}).refine((value) => Object.keys(value).some((key) => key !== 'id'), {
  message: 'Provide at least one order field to update.',
});

export async function GET(request: Request) {
  const staff = await getStaff();
  if (!staff) {
    return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  }

  if (!canReadStaffOrders(staff)) {
    return NextResponse.json({ error: 'You do not have permission to view orders.' }, { status: 403 });
  }

  const url = new URL(request.url);
  const q = (url.searchParams.get('q') || '').trim().slice(0, 100);
  const status = url.searchParams.get('status') || '';
  const validStatus = orderStatus.safeParse(status);
  const requestedPage = Number.parseInt(url.searchParams.get('page') || '1', 10);
  const page = Number.isFinite(requestedPage) ? Math.max(1, Math.min(requestedPage, 10000)) : 1;
  const pageSize = 50;
  try {
    const orders = await prisma.order.findMany({
      where: {
        ...(validStatus.success ? { status: validStatus.data } : {}),
        ...(q ? {
          OR: [
            { number: { contains: q.toUpperCase() } },
            { phone: { contains: q } },
            { name: { contains: q, mode: 'insensitive' } },
          ],
        } : {}),
      },
      select: {
        id: true,
        number: true,
        name: true,
        phone: true,
        email: true,
        address: true,
        district: true,
        area: true,
        note: true,
        subtotal: true,
        shipping: true,
        total: true,
        status: true,
        paymentMethod: true,
        paymentStatus: true,
        courier: true,
        trackingCode: true,
        adminNote: true,
        createdAt: true,
        items: {
          select: { id: true, name: true, image: true, variantLabel: true, price: true, qty: true },
        },
      },
      orderBy: { createdAt: 'desc' },
      skip: (page - 1) * pageSize,
      take: pageSize + 1,
    });
    return NextResponse.json({ orders: orders.slice(0, pageSize), page, hasMore: orders.length > pageSize }, {
      headers: { 'Cache-Control': 'private, no-store, max-age=0' },
    });
  } catch (error) {
    console.error('Mobile staff order listing failed', error);
    return NextResponse.json({ error: 'Could not load orders.' }, { status: 500 });
  }
}

export async function PATCH(request: Request) {
  const staff = await getStaff();
  if (!staff) {
    return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  }

  if (!canManageStaffOrders(staff)) {
    return NextResponse.json({ error: 'You do not have permission to manage orders.' }, { status: 403 });
  }

  const parsed = updateSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Check the order details and try again.' }, { status: 400 });
  }

  const { id, status, courier, trackingCode, adminNote } = parsed.data;
  const existing = await prisma.order.findUnique({ where: { id } });
  if (!existing) {
    return NextResponse.json({ error: 'Order not found.' }, { status: 404 });
  }

  try {
    if (status) {
      await setOrderStatus(id, status);
    }
    const updated = await prisma.order.update({
      where: { id },
      data: {
        ...(status === 'DELIVERED' && existing.paymentMethod === 'COD' ? { paymentStatus: 'PAID' } : {}),
        ...(courier !== undefined ? { courier: courier || null } : {}),
        ...(trackingCode !== undefined ? { trackingCode: trackingCode || null } : {}),
        ...(adminNote !== undefined ? { adminNote: adminNote || null } : {}),
      },
      select: { id: true, number: true, status: true, paymentStatus: true },
    });
    await audit(staff.email, 'Mobile order updated', `${updated.number} → ${updated.status}/${updated.paymentStatus}`);
    revalidatePath('/admin/orders');
    revalidatePath('/admin/orders/' + id);
    return NextResponse.json({ ok: true, order: updated });
  } catch (error) {
    if (error instanceof OrderError) {
      return NextResponse.json({ error: error.message }, { status: 400 });
    }
    console.error('Mobile staff order update failed', error);
    return NextResponse.json({ error: 'Could not update this order.' }, { status: 500 });
  }
}
