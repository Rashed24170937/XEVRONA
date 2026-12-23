import { NextResponse } from 'next/server';
import { requireAdminPermission } from '@/lib/auth';
import { prisma } from '@/lib/prisma';

function csvCell(value: unknown) {
  let s = String(value ?? '');
  if (/^[=+@\-\t\r]/.test(s)) s = "'" + s;
  return '"' + s.replace(/"/g, '""') + '"';
}

export async function GET() {
  await requireAdminPermission('canReadOrders');
  const orders = await prisma.order.findMany({
    orderBy: { createdAt: 'desc' },
    take: 5000,
    include: { items: true },
  });
  const header = ['Order Number','Created At','Customer','Phone','Email','Address','District','Area','Subtotal BDT','Shipping BDT','Total BDT','Order Status','Payment Method','Payment Status','Courier','Tracking Code','Items'];
  const rows = orders.map((o) => [
    o.number, o.createdAt.toISOString(), o.name, o.phone, o.email, o.address, o.district, o.area,
    o.subtotal, o.shipping, o.total, o.status, o.paymentMethod, o.paymentStatus, o.courier, o.trackingCode,
    o.items.map((i) => `${i.name} x ${i.qty}`).join('; '),
  ]);
  const csv = '\uFEFF' + [header, ...rows].map((row) => row.map(csvCell).join(',')).join('\r\n');
  return new NextResponse(csv, {
    headers: {
      'Content-Type': 'text/csv; charset=utf-8',
      'Content-Disposition': 'attachment; filename="xevrona-orders.csv"',
      'Cache-Control': 'no-store',
    },
  });
}
