import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { audit } from '@/lib/audit';

const schema = z.object({ reason: z.string().trim().min(12).max(500) });

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff || staff.role !== 'SUPER_ADMIN') return NextResponse.json({ error: 'Super Admin access required.' }, { status: 403 });
  if (!staff.lastLoginAt || Date.now() - staff.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'Sign in again before requesting recovery.' }, { status: 403 });
  }
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Provide a recovery reason (12–500 characters).' }, { status: 400 });

  await prisma.staffRecoveryRequest.updateMany({ where: { targetStaffId: staff.id, status: { in: ['PENDING', 'APPROVED'] }, expiresAt: { lte: new Date() } }, data: { status: 'EXPIRED', codeHash: null } });
  const recent = await prisma.staffRecoveryRequest.count({
    where: { requesterStaffId: staff.id, createdAt: { gt: new Date(Date.now() - 24 * 60 * 60 * 1000) } },
  });
  if (recent >= 3) return NextResponse.json({ error: 'Recovery request limit reached. Try again later.' }, { status: 429 });

  const pending = await prisma.staffRecoveryRequest.findFirst({
    where: { targetStaffId: staff.id, status: { in: ['PENDING', 'APPROVED'] }, expiresAt: { gt: new Date() } },
  });
  if (pending) return NextResponse.json({ error: 'An active recovery request already exists.' }, { status: 409 });

  let request;
  try {
    request = await prisma.staffRecoveryRequest.create({
      data: { targetStaffId: staff.id, requesterStaffId: staff.id, reason: parsed.data.reason, expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1000) },
      select: { id: true, status: true, expiresAt: true },
    });
  } catch (error) {
    if (error && typeof error === 'object' && 'code' in error && error.code === 'P2002') return NextResponse.json({ error: 'An active recovery request already exists.' }, { status: 409 });
    throw error;
  }
  await audit(staff.email, 'Super Admin passkey recovery requested', request.id);
  return NextResponse.json({ ok: true, request });
}
