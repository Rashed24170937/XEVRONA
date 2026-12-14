import crypto from 'node:crypto';
import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { createStaffSession, getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { audit } from '@/lib/audit';

const schema = z.object({ id: z.string().min(1), code: z.string().regex(/^\d{8}$/) });
function hashCode(id: string, code: string) {
  const secret = process.env.AUTH_SECRET;
  if (!secret || secret.length < 32) throw new Error('AUTH_SECRET is not configured');
  return crypto.createHmac('sha256', secret).update('staff-recovery:' + id + ':' + code).digest('hex');
}

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff || staff.role !== 'SUPER_ADMIN') return NextResponse.json({ error: 'Super Admin access required.' }, { status: 403 });
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter the 8-digit recovery code.' }, { status: 400 });

  const recovery = await prisma.staffRecoveryRequest.findFirst({
    where: { id: parsed.data.id, targetStaffId: staff.id, status: 'APPROVED', expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
  });
  if (!recovery?.codeHash) return NextResponse.json({ error: 'Recovery code is invalid or expired.' }, { status: 401 });

  const expected = Buffer.from(hashCode(recovery.id, parsed.data.code));
  const actual = Buffer.from(recovery.codeHash);
  if (expected.length !== actual.length || !crypto.timingSafeEqual(expected, actual)) {
    await prisma.staffRecoveryRequest.updateMany({
      where: { id: recovery.id, status: 'APPROVED', attempts: { lt: 5 }, expiresAt: { gt: new Date() } },
      data: { attempts: { increment: 1 } },
    });
    return NextResponse.json({ error: 'Recovery code is invalid or expired.' }, { status: 401 });
  }

  const completed = await prisma.$transaction(async (tx) => {
    const used = await tx.staffRecoveryRequest.updateMany({
      where: { id: recovery.id, targetStaffId: staff.id, status: 'APPROVED', codeHash: recovery.codeHash, attempts: { lt: 5 }, expiresAt: { gt: new Date() } },
      data: { status: 'CONSUMED', consumedAt: new Date(), codeHash: null },
    });
    if (used.count !== 1) return false;
    await tx.staffPasskey.deleteMany({ where: { staffId: staff.id } });
    await tx.staff.update({ where: { id: staff.id }, data: { sessionVersion: { increment: 1 } } });
    return true;
  });
  if (!completed) return NextResponse.json({ error: 'Recovery code was already used or expired.' }, { status: 401 });

  await createStaffSession(staff.id);
  await audit(staff.email, 'Super Admin passkey recovery completed', recovery.id);
  return NextResponse.json({ ok: true, removedPasskeys: true });
}
