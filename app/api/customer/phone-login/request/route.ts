import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { startPhoneVerification } from '@/lib/twilio-verify';

export const dynamic = 'force-dynamic';

const schema = z.object({
  phone: z.string().trim().regex(/^\+[1-9]\d{7,14}$/),
});

export async function POST(req: Request) {
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json(
      { error: 'Enter a valid phone number in international format, e.g. +8801XXXXXXXXX.' },
      { status: 400 },
    );
  }

  const phone = parsed.data.phone;
  // Do not reveal whether a phone number belongs to an account. Only send a
  // verification message when exactly one customer is linked to this number.
  const matches = await prisma.customer.findMany({
    where: { phone },
    select: { id: true },
    take: 2,
  });

  if (matches.length === 1) {
    try {
      await startPhoneVerification(phone);
    } catch (error) {
      console.error('Twilio phone sign-in request failed', error);
      return NextResponse.json(
        { error: 'SMS verification is temporarily unavailable. Please try again later.' },
        { status: 503 },
      );
    }
  }

  return NextResponse.json({
    ok: true,
    message: 'If this number is linked to an account, an SMS verification code will be sent.',
  });
}
