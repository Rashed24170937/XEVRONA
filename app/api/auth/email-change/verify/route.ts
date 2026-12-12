import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { audit } from '@/lib/audit';

const schema = z.object({ email: z.string().email().max(254), code: z.string().regex(/^\\d{6}$/) });
const hash = (email: string, code: string) => crypto.createHash('sha256').update(`${email}:${code}:${process.env.AUTH_SECRET}`).digest('hex');

export async function POST(req: Request) {
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please log in again.' }, { status: 401 });
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter the six-digit verification code.' }, { status: 400 });
  const email = parsed.data.email.trim().toLowerCase();
  if (await prisma.staff.findUnique({ where: { email } })) return NextResponse.json({ error: 'This email is already in use.' }, { status: 409 });
  const otp = await prisma.otpCode.findFirst({ where: { email, used: false, expiresAt: { gt: new Date() } }, orderBy: { createdAt: 'desc' } });
  if (!otp || otp.attempts >= 5) return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });
  const a = Buffer.from(hash(email, parsed.data.code.trim()));
  const b = Buffer.from(otp.codeHash);
  const ok = a.length === b.length && crypto.timingSafeEqual(a, b);
  if (!ok) {
    await prisma.otpCode.update({ where: { id: otp.id }, data: { attempts: { increment: 1 } } });
    return NextResponse.json({ error: 'Code is invalid or expired.' }, { status: 401 });
  }
  await prisma.$transaction([
    prisma.otpCode.update({ where: { id: otp.id }, data: { used: true } }),
    prisma.staff.update({ where: { id: staff.id }, data: { email } }),
  ]);
  await audit(email, 'Staff email updated', `Previous email: ${staff.email}`);
  return NextResponse.json({ ok: true });
}