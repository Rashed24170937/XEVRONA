import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { getCustomer } from '@/lib/customer-auth';

export async function GET() {
  const customer = await getCustomer();
  if (!customer) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  const [profile, logs] = await Promise.all([
    prisma.customer.findUnique({
      where: { id: customer.id },
      select: { phone: true },
    }),
    prisma.customerAccountLog.findMany({
      where: { customerId: customer.id },
      orderBy: { createdAt: 'desc' },
      take: 50,
      select: {
        id: true,
        event: true,
        detail: true,
        phone: true,
        createdAt: true,
      },
    }),
  ]);

  return NextResponse.json({
    phone: profile?.phone ?? null,
    logs: logs.map((log) => ({
      ...log,
      createdAt: log.createdAt.toISOString(),
    })),
  });
}
