import { prisma } from './prisma';
import { dayKey } from './format';

const alive = (s: string) => s !== 'CANCELLED' && s !== 'RETURNED';

export async function getStats() {
  const now = new Date();
  const from = new Date(now.getTime() - 31 * 864e5);

  const [orders, pending, lowStock, activeProducts, recent, topRaw, byStatusRaw] = await Promise.all([
    prisma.order.findMany({ where: { createdAt: { gte: from } }, select: { createdAt: true, total: true, status: true } }),
    prisma.order.count({ where: { status: 'PENDING' } }),
    prisma.product.findMany({ where: { active: true }, orderBy: { stock: 'asc' }, select: { id: true, name: true, stock: true, lowStockThreshold: true } }).then((rows) => rows.filter((p) => p.stock <= p.lowStockThreshold).slice(0, 6)),
    prisma.product.count({ where: { active: true } }),
    prisma.order.findMany({ orderBy: { createdAt: 'desc' }, take: 7 }),
    prisma.orderItem.groupBy({
      by: ['name'],
      where: { order: { createdAt: { gte: from }, status: { notIn: ['CANCELLED', 'RETURNED'] } } },
      _sum: { qty: true },
      orderBy: { _sum: { qty: 'desc' } },
      take: 5,
    }),
    prisma.order.groupBy({ by: ['status'], _count: { _all: true } }),
  ]);

  const series: { label: string; value: number }[] = [];
  for (let i = 29; i >= 0; i--) {
    const key = dayKey(new Date(now.getTime() - i * 864e5));
    const value = orders.filter((o) => alive(o.status) && dayKey(o.createdAt) === key).reduce((a, o) => a + o.total, 0);
    series.push({ label: key.slice(5), value });
  }

  const todayKey = dayKey(now);
  const month = orders.filter((o) => alive(o.status) && dayKey(o.createdAt) >= series[0].label && dayKey(o.createdAt) >= dayKey(new Date(now.getTime() - 29 * 864e5)));
  const todayOrders = orders.filter((o) => alive(o.status) && dayKey(o.createdAt) === todayKey);

  return {
    series,
    todaySales: todayOrders.reduce((a, o) => a + o.total, 0),
    todayCount: todayOrders.length,
    monthSales: month.reduce((a, o) => a + o.total, 0),
    monthCount: month.length,
    pending,
    lowStock,
    activeProducts,
    recent,
    top: topRaw.map((t) => ({ name: t.name, qty: t._sum.qty || 0 })),
    byStatus: byStatusRaw.map((s) => ({ status: s.status, count: s._count._all })),
  };
}
