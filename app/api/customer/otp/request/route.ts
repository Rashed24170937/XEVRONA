import { isTrustedSameOrigin } from '@/lib/request-security';
import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { customerCodeHash, normalizeEmail } from '@/lib/customer-auth';
import { mailLayout, sendMail } from '@/lib/mail';

const schema = z.object({ email: z.string().email(), name: z.string().trim().min(1).max(80).optional() });
export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const p = schema.safeParse(await req.json().catch(() => null));
  if (!p.success) return NextResponse.json({ error: 'Enter a valid email address' }, { status: 400 });
  const email = normalizeEmail(p.data.email);
  const recent = await prisma.customerOtpCode.count({ where: { email, createdAt: { gt: new Date(Date.now()-10*60*1000) } } });
  if (recent >= 3) return NextResponse.json({ error: 'Too many codes requested. Try again in 10 minutes.' }, { status: 429 });
  const code = String(crypto.randomInt(100000, 1000000));
  await prisma.customerOtpCode.updateMany({ where: { email, used: false }, data: { used: true } });
  await prisma.customerOtpCode.create({ data: { email, codeHash: customerCodeHash(email, code), expiresAt: new Date(Date.now()+10*60*1000) } });
  try {
    await sendMail({ to: email, subject: 'Your XEVRONA sign-in code',
      html: mailLayout('Your sign-in code', `<p>Use this code to sign in to your XEVRONA account:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p style="color:#777">Valid for 10 minutes. Do not share this code.</p>`) });
  } catch (e) {
    await prisma.customerOtpCode.updateMany({ where: { email, codeHash: customerCodeHash(email, code) }, data: { used: true } });
    console.error('Customer OTP email failed', e);
    return NextResponse.json({ error: 'Could not send the email. Please try again later.' }, { status: 503 });
  }
  return NextResponse.json({ ok: true });
}
