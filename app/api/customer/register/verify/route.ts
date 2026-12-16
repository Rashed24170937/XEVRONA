import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createCustomerSession, customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { hashPassword } from '@/lib/password';

const schema = z.object({
  name: z.string().trim().min(1).max(80),
  email: z.string().trim().email().max(254),
  password: z.string().min(6).max(15),
  code: z.string().regex(/^\d{6}$/),
});
export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter the 6-digit code and valid account details.' }, { status: 400 });
  const { name, password } = parsed.data;
  const email = normalizeEmail(parsed.data.email);
  const otp = await prisma.customerOtpCode.findFirst({ where: { email, used: false, expiresAt: { gt: new Date() } }, orderBy: { createdAt: 'desc' } });
  if (!otp || otp.attempts >= 5) return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
  const supplied = Buffer.from(customerCodeHash(email, 'register:' + parsed.data.code));
  const stored = Buffer.from(otp.codeHash);
  const valid = supplied.length === stored.length && crypto.timingSafeEqual(supplied, stored);
  if (!valid) {
    await prisma.customerOtpCode.updateMany({ where: { id: otp.id, used: false, attempts: { lt: 5 } }, data: { attempts: { increment: 1 } } });
    return NextResponse.json({ error: 'Incorrect verification code.' }, { status: 401 });
  }
  const consumed = await prisma.customerOtpCode.updateMany({ where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } }, data: { used: true } });
  if (consumed.count !== 1) return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
  const existing = await prisma.customer.findUnique({ where: { email }, select: { id: true, passwordHash: true } });
  if (existing?.passwordHash) return NextResponse.json({ error: 'An account already exists for this email.' }, { status: 409 });
  const passwordHash = await hashPassword(password);
  const customer = await prisma.customer.upsert({
    where: { email },
    create: { email, name, passwordHash },
    update: { name, passwordHash },
  });
  await createCustomerSession(customer.id);
  await prisma.customerAccountLog.create({ data: { customerId: customer.id, event: existing ? 'PASSWORD_ADDED' : 'ACCOUNT_CREATED', detail: 'Account created with verified email and password', phone: customer.phone } });
  return NextResponse.json({ ok: true, redirect: '/' });
}
