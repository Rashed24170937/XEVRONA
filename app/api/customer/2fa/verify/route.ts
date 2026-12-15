import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getCustomer, customerCodeHash } from '@/lib/customer-auth';

const schema = z.object({
  code: z.string().regex(/^\d{6}$/),
  enabled: z.boolean(),
});

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Enter the 6-digit code.' }, { status: 400 });
  }

  const email = `customer-2fa:${customer.id}`;
  const otp = await prisma.customerOtpCode.findFirst({
    where: { email, used: false, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
  });
  if (!otp || otp.attempts >= 5) {
    return NextResponse.json({ error: 'Code expired. Request another.' }, { status: 401 });
  }

  const suppliedHash = Buffer.from(customerCodeHash(email, parsed.data.code));
  const storedHash = Buffer.from(otp.codeHash);
  const valid = suppliedHash.length === storedHash.length && crypto.timingSafeEqual(suppliedHash, storedHash);

  if (!valid) {
    await prisma.customerOtpCode.updateMany({
      where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { attempts: { increment: 1 } },
    });
    return NextResponse.json({ error: 'Incorrect code.' }, { status: 401 });
  }

  // OTP consumption and the 2FA setting change commit together exactly once.
  const updated = await prisma.$transaction(async (tx) => {
    const consumed = await tx.customerOtpCode.updateMany({
      where: { id: otp.id, used: false, expiresAt: { gt: new Date() }, attempts: { lt: 5 } },
      data: { used: true },
    });
    if (consumed.count !== 1) return false;

    await tx.customer.update({
      where: { id: customer.id },
      data: { twoFactorEnabled: parsed.data.enabled },
    });
    return true;
  });

  if (!updated) {
    return NextResponse.json({ error: 'Code expired. Request another.' }, { status: 401 });
  }

  await prisma.customerAccountLog.create({
    data: {
      customerId: customer.id,
      event: 'SECURITY_SETTING_CHANGED',
      detail: parsed.data.enabled ? 'Two-factor authentication enabled' : 'Two-factor authentication disabled',
      phone: customer.phone,
    },
  });

  return NextResponse.json({ ok: true, enabled: parsed.data.enabled });
}
