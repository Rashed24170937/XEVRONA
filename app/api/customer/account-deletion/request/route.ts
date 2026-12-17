import crypto from 'crypto';
import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { customerCodeHash, getCustomer } from '@/lib/customer-auth';
import { mailLayout, sendMail } from '@/lib/mail';

export const dynamic = 'force-dynamic';

export async function POST() {
  const customer = await getCustomer();
  if (!customer) {
    return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  }

  const recent = await prisma.customerAccountDeletionChallenge.count({
    where: { customerId: customer.id, createdAt: { gt: new Date(Date.now() - 30 * 60 * 1000) } },
  });
  if (recent >= 3) {
    return NextResponse.json({ error: 'Too many deletion codes requested. Try again in 30 minutes.' }, { status: 429 });
  }

  const code = String(crypto.randomInt(100000, 1000000));
  await prisma.customerAccountDeletionChallenge.updateMany({
    where: { customerId: customer.id, used: false },
    data: { used: true },
  });
  await prisma.customerAccountDeletionChallenge.create({
    data: {
      customerId: customer.id,
      codeHash: customerCodeHash(customer.email, code),
      expiresAt: new Date(Date.now() + 10 * 60 * 1000),
    },
  });

  try {
    await sendMail({
      to: customer.email,
      subject: 'Confirm your XEVRONA account deletion',
      html: mailLayout(
        'Confirm account deletion',
        `<p>We received a request to permanently delete your XEVRONA customer account.</p><p>Enter this verification code in the app to confirm:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p>This code expires in 10 minutes. If you did not request deletion, ignore this email and change your password.</p>`,
      ),
    });
  } catch (error) {
    await prisma.customerAccountDeletionChallenge.updateMany({
      where: { customerId: customer.id, codeHash: customerCodeHash(customer.email, code), used: false },
      data: { used: true },
    });
    console.error('Account deletion verification email failed', error);
    return NextResponse.json({ error: 'Could not send the verification email. Please try again later.' }, { status: 503 });
  }

  return NextResponse.json({ ok: true, expiresInSeconds: 600 });
}
