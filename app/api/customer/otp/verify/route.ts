import { NextResponse } from 'next/server';
import crypto from 'crypto';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { createCustomerSession, customerCodeHash, normalizeEmail } from '@/lib/customer-auth';

const schema = z.object({ email: z.string().email(), code: z.string().regex(/^\d{6}$/), name: z.string().trim().min(1).max(80).optional() });
export async function POST(req: Request) {
  const p = schema.safeParse(await req.json().catch(() => null));
  if (!p.success) return NextResponse.json({ error: 'Enter the 6-digit code' }, { status: 400 });
  const email = normalizeEmail(p.data.email);
  const otp = await prisma.customerOtpCode.findFirst({ where: { email, used: false, expiresAt: { gt: new Date() } }, orderBy: { createdAt: 'desc' } });
  if (!otp || otp.attempts >= 5) return NextResponse.json({ error: 'Code expired. Request a new one.' }, { status: 401 });
  const a = Buffer.from(customerCodeHash(email, p.data.code)), b = Buffer.from(otp.codeHash);
  if (a.length !== b.length || !crypto.timingSafeEqual(a,b)) {
    await prisma.customerOtpCode.update({ where: { id: otp.id }, data: { attempts: { increment: 1 } } });
    return NextResponse.json({ error: 'Incorrect code' }, { status: 401 });
  }
  await prisma.customerOtpCode.update({ where: { id: otp.id }, data: { used: true } });
  const customer = await prisma.customer.upsert({ where: { email },
    create: { email, name: p.data.name || email.split('@')[0] },
    update: p.data.name ? { name: p.data.name } : {} });
  await createCustomerSession(customer.id);
  return NextResponse.json({ ok: true, redirect: '/account' });
}
