import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';
import { checkPhoneVerification } from '@/lib/twilio-verify';

const schema = z.object({
  phone: z.string().trim().regex(/^\+[1-9]\d{7,14}$/),
  code: z.string().trim().regex(/^\d{4,10}$/),
});

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Enter the phone number and verification code.' }, { status: 400 });

  const { phone, code } = parsed.data;
  const existing = await prisma.customer.findFirst({ where: { phone, NOT: { id: customer.id } }, select: { id: true } });
  if (existing) return NextResponse.json({ error: 'This phone number is already linked to another account.' }, { status: 409 });

  try {
    const approved = await checkPhoneVerification(phone, code);
    if (!approved) return NextResponse.json({ error: 'Incorrect or expired verification code.' }, { status: 401 });

    const previous = await prisma.customer.findUnique({ where: { id: customer.id }, select: { phone: true } });
    if (!previous) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });

    await prisma.$transaction(async (tx) => {
      const conflict = await tx.customer.findFirst({ where: { phone, NOT: { id: customer.id } }, select: { id: true } });
      if (conflict) throw new Error('PHONE_ALREADY_LINKED');
      await tx.customer.update({ where: { id: customer.id }, data: { phone } });
      await tx.customerAccountLog.create({
        data: { customerId: customer.id, event: 'PHONE_NUMBER_CHANGED', detail: 'Phone number changed after Twilio SMS verification', phone },
      });
    });
    return NextResponse.json({ ok: true, phone });
  } catch (error) {
    if (error instanceof Error && error.message === 'PHONE_ALREADY_LINKED') {
      return NextResponse.json({ error: 'This phone number is already linked to another account.' }, { status: 409 });
    }
    console.error('Twilio phone verification check failed', error);
    return NextResponse.json({ error: 'Could not verify this phone number. Please try again.' }, { status: 503 });
  }
}
