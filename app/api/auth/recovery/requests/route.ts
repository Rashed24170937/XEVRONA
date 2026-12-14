import { NextResponse } from 'next/server';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';

export async function GET() {
  const staff = await getStaff();
  if (!staff || staff.role !== 'SUPER_ADMIN') return NextResponse.json({ error: 'Super Admin access required.' }, { status: 403 });
  const requests = await prisma.staffRecoveryRequest.findMany({
    where: { status: 'PENDING', expiresAt: { gt: new Date() }, requesterStaffId: { not: staff.id } },
    orderBy: { createdAt: 'asc' },
    take: 20,
    select: {
      id: true, reason: true, createdAt: true, expiresAt: true,
      target: { select: { name: true, email: true } },
      requester: { select: { name: true, email: true } },
    },
  });
  return NextResponse.json({ requests });
}
