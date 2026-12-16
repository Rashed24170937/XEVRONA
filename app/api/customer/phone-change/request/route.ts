import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';

export const dynamic = 'force-dynamic';

const schema = z.object({
  phone: z.string().trim().max(30).refine(
    (value) => value === '' || /^\\+[1-9]\\d{7,14}$/.test(value),
    'Enter a valid phone number in international format, e.g. +8801XXXXXXXXX.',
  ),
});

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json(
      { error: 'Enter a valid phone number in international format, e.g. +8801XXXXXXXXX.' },
      { status: 400 },
    );
  }

  const phone = parsed.data.phone || null;
  if (phone) {
    const existing = await prisma.customer.findFirst({
      where: { phone, NOT: { id: customer.id } },
      select: { id: true },
    });
    if (existing) {
      return NextResponse.json(
        { error: 'This phone number is already linked to another account.' },
        { status: 409 },
      );
    }
  }

  try {
    await prisma.$transaction(async (tx) => {
      const conflict = phone
        ? await tx.customer.findFirst({
            where: { phone, NOT: { id: customer.id } },
            select: { id: true },
          })
        : null;
      if (conflict) throw new Error('PHONE_ALREADY_LINKED');

      await tx.customer.update({
        where: { id: customer.id },
        data: { phone },
      });
      await tx.customerAccountLog.create({
        data: {
          customerId: customer.id,
          event: 'PHONE_NUMBER_CHANGED',
          detail: 'Phone number saved without SMS verification; ownership is unverified',
          phone,
        },
      });
    });
    return NextResponse.json({ ok: true, phone, verified: false });
  } catch (error) {
    if (error instanceof Error && error.message === 'PHONE_ALREADY_LINKED') {
      return NextResponse.json(
        { error: 'This phone number is already linked to another account.' },
        { status: 409 },
      );
    }
    console.error('Customer phone number save failed', error);
    return NextResponse.json({ error: 'Could not save this phone number.' }, { status: 500 });
  }
}
