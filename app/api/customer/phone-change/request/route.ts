import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';
import { startPhoneVerification } from '@/lib/twilio-verify';

const schema = z.object({ phone: z.string().trim().regex(/^\+[1-9]\d{7,14}$/) });

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Enter a valid phone number in international format, e.g. +8801XXXXXXXXX.' }, { status: 400 });
  }

  const phone = parsed.data.phone;
  const current = await prisma.customer.findUnique({ where: { id: customer.id }, select: { phone: true } });
  if (!current) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  if (current.phone === phone) return NextResponse.json({ error: 'This is already your linked phone number.' }, { status: 400 });

  const existing = await prisma.customer.findFirst({ where: { phone, NOT: { id: customer.id } }, select: { id: true } });
  if (existing) return NextResponse.json({ error: 'This phone number is already linked to another account.' }, { status: 409 });

  try {
    await startPhoneVerification(phone);
    return NextResponse.json({ ok: true });
  } catch (error) {
    console.error('Twilio phone verification request failed', error);
    return NextResponse.json({ error: 'SMS verification is temporarily unavailable. Please try again later.' }, { status: 503 });
  }
}
