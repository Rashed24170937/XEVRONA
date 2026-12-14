import { isTrustedSameOrigin } from '@/lib/request-security';
import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { createStaffSession, getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { audit } from '@/lib/audit';

const schema = z.object({ email: z.string().email().max(254), code: z.string().regex(/^\d{6}$/) });
const hash = (email: string, code: string) => crypto.createHash('sha256').update(`${email}:${code}:${process.env.AUTH_SECRET}`).digest('hex');

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please log in again.' }, { status: 401 });
  if (!staff.lastLoginAt || Date.now() - staff.lastLoginAt.getTime() > 10 * 60 * 1000) {
    return NextResponse.json({ error: 'Sign in again before changing account security settings.' }, { status: 403 });
  }
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter the six-digit verification code.' }, { status: 400 });
  const email = parsed.data.email.trim().toLowerCase();
  if (await prisma.staff.findUnique({ where: { email } })) return NextResponse.json({ error: 'This email is already in use.' }, { status: 409 });

  const otp = await prisma.otpCode.findFirst({
    where: { email, used: false, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
  });
  if (!otp || otp.attempts >= 5) return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });

  const a = Buffer.from(hash(email, parsed.data.code.trim()));
  const b = Buffer.from(otp.codeHash);
  const ok = a.length === b.length && crypto.timingSafeEqual(a, b);
  if (!ok) {
    await prisma.otpCode.updateMany({
      where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { attempts: { increment: 1 } },
    });
    return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });
  }

  // Consume the code conditionally inside the same transaction as the email update.
  // A replayed or concurrent request can therefore change the email only once.
  const changed = await prisma.$transaction(async (tx) => {
    const consumed = await tx.otpCode.updateMany({
      where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { used: true },
    });
    if (consumed.count !== 1) return false;

    await tx.staff.update({
      where: { id: staff.id },
      data: { email, sessionVersion: { increment: 1 } },
    });
    return true;
  });

  if (!changed) return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });
  await createStaffSession(staff.id);
  await audit(email, 'Staff email updated', `Previous email: ${staff.email}`);
  return NextResponse.json({ ok: true });
}
