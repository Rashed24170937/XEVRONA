import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { getStaff } from '@/lib/auth';
import { getStats } from '@/lib/stats';

export const dynamic = 'force-dynamic';

export async function GET() {
  const staff = await getStaff();
  if (!staff) {
    return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  }

  try {
    const stats = await getStats();
    const payload: Record<string, unknown> = {
      staff: {
        id: staff.id,
        name: staff.name,
        email: staff.email,
        image: staff.image,
        role: staff.role,
      },
      permissions: {
        canReadProducts: staff.role === 'SUPER_ADMIN' || staff.canReadProducts || staff.canManageProducts,
        canCreateProducts: staff.role === 'SUPER_ADMIN' || staff.canCreateProducts || staff.canManageProducts,
        canEditProducts: staff.role === 'SUPER_ADMIN' || staff.canEditProducts || staff.canManageProducts,
        canPublishProducts: staff.role === 'SUPER_ADMIN' || staff.canPublishProducts || staff.canManageProducts,
        canArchiveProducts: staff.role === 'SUPER_ADMIN' || staff.canArchiveProducts || staff.canManageProducts,
        canDeleteProducts: staff.role === 'SUPER_ADMIN' || staff.canDeleteProducts || staff.canManageProducts,
        canManageInventory: staff.role === 'SUPER_ADMIN' || staff.canManageInventory || staff.canManageProducts,
      },
      stats: {
        todaySales: stats.todaySales,
        todayCount: stats.todayCount,
        monthSales: stats.monthSales,
        monthCount: stats.monthCount,
        pending: stats.pending,
        activeProducts: stats.activeProducts,
        lowStock: stats.lowStock.map(({ id, name, stock }) => ({ id, name, stock })),
        recentOrders: stats.recent.map((order) => ({
          id: order.id,
          number: order.number,
          name: order.name,
          total: order.total,
          status: order.status,
          createdAt: order.createdAt,
        })),
      },
    };

    if (staff.role === 'SUPER_ADMIN') {
      const [total, collected, activeStaff, customers] = await Promise.all([
        prisma.order.aggregate({
          where: { status: { notIn: ['CANCELLED', 'RETURNED'] } },
          _sum: { total: true },
          _count: true,
        }),
        prisma.order.aggregate({
          where: { paymentStatus: 'PAID' },
          _sum: { total: true },
        }),
        prisma.staff.count({ where: { active: true } }),
        prisma.order.groupBy({ by: ['phone'] }),
      ]);
      payload.superAdmin = {
        totalSales: total._sum.total || 0,
        totalOrders: total._count,
        collected: collected._sum.total || 0,
        activeStaff,
        customerCount: customers.length,
      };
    }

    return NextResponse.json(payload, {
      headers: { 'Cache-Control': 'private, no-store, max-age=0' },
    });
  } catch (error) {
    console.error('Mobile staff dashboard failed', error);
    return NextResponse.json({ error: 'Could not load the staff dashboard.' }, { status: 500 });
  }
}
