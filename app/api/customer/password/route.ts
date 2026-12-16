import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getCustomer, customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { hashPassword, verifyPassword } from '@/lib/password';

const schema = z.object({
  current: z.string().max(128).optional().default(''),
  next: z.string().min(6).max(15),
  email: z.string().email().optional(),
  code: z.string().regex(/^\\d{6}$/).optional(),
});

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'New password must be 6–15 characters.' }, { status: 400 });
  }

  // Password recovery is authorized by a short-lived, one-time email code.
  if (parsed.data.email && parsed.data.code) {
    const email = normalizeEmail(parsed.data.email);
    const otp = await prisma.customerOtpCode.findFirst({
      where: { email, used: false, expiresAt: { gt: new Date() } },
      orderBy: { createdAt: 'desc' },
    });
    if (!otp || otp.attempts >= 5) {
      return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
    }
    const supplied = Buffer.from(customerCodeHash(email, 'reset:' + parsed.data.code));
    const stored = Buffer.from(otp.codeHash);
    const valid = supplied.length === stored.length && crypto.timingSafeEqual(supplied, stored);
    if (!valid) {
      await prisma.customerOtpCode.updateMany({
        where: { id: otp.id, used: false, attempts: { lt: 5 } },
        data: { attempts: { increment: 1 } },
      });
      return NextResponse.json({ error: 'Incorrect verification code.' }, { status: 401 });
    }
    const consumed = await prisma.customerOtpCode.updateMany({
      where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { used: true },
    });
    if (consumed.count !== 1) {
      return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
    }
    const customer = await prisma.customer.findUnique({ where: { email }, select: { id: true } });
    if (!customer) return NextResponse.json({ error: 'Account not found.' }, { status: 404 });
    await prisma.customer.update({
      where: { id: customer.id },
      data: { passwordHash: await hashPassword(parsed.data.next) },
    });
    await prisma.customerAccountLog.create({
      data: { customerId: customer.id, event: 'PASSWORD_RESET', detail: 'Password reset after email verification' },
    });
    return NextResponse.json({ ok: true });
  }

  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  const latest = await prisma.customer.findUnique({ where: { id: customer.id }, select: { passwordHash: true } });
  if (latest?.passwordHash && !(await verifyPassword(parsed.data.current, latest.passwordHash))) {
    return NextResponse.json({ error: 'Current password is incorrect.' }, { status: 400 });
  }
  await prisma.customer.update({
    where: { id: customer.id },
    data: { passwordHash: await hashPassword(parsed.data.next) },
  });
  return NextResponse.json({ ok: true });
}
