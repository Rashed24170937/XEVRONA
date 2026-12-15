import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getCustomer } from '@/lib/customer-auth';

const schema = z.object({
  name: z.string().trim().min(1).max(80),
  phone: z.string().trim().max(30).nullable().optional(),
  gender: z.enum(['Female', 'Male', 'Prefer not to say']).nullable().optional(),
  dateOfBirth: z.string().nullable().optional(),
  shippingAddress: z.string().trim().max(500).nullable().optional(),
  shippingCity: z.string().trim().max(100).nullable().optional(),
  shippingPostalCode: z.string().trim().max(20).nullable().optional(),
  shippingCountry: z.string().trim().max(100).nullable().optional(),
});

export async function GET() {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });

  const profile = await prisma.customer.findUnique({
    where: { id: customer.id },
    select: {
      id: true, xevronaId: true, email: true, name: true, image: true, phone: true, gender: true,
      dateOfBirth: true, shippingAddress: true, shippingCity: true,
      shippingPostalCode: true, shippingCountry: true, twoFactorEnabled: true,
    },
  });
  if (!profile) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  return NextResponse.json({
    ...profile,
    dateOfBirth: profile.dateOfBirth?.toISOString() ?? null,
  });
}

export async function PATCH(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Please check your profile details.' }, { status: 400 });
  }

  const data = parsed.data;
  const current = await prisma.customer.findUnique({
    where: { id: customer.id },
    select: { phone: true },
  });
  if (!current) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  if (data.phone !== undefined && (data.phone || null) !== current.phone) {
    return NextResponse.json(
      { error: 'Use the verified linked-phone process to change your phone number.' },
      { status: 400 },
    );
  }
  const dateOfBirth = data.dateOfBirth ? new Date(data.dateOfBirth) : null;
  if (dateOfBirth && Number.isNaN(dateOfBirth.getTime())) {
    return NextResponse.json({ error: 'Enter a valid date of birth.' }, { status: 400 });
  }

  await prisma.$transaction(async (tx) => {
    await tx.customer.update({
      where: { id: customer.id },
      data: {
        name: data.name,
        gender: data.gender || null,
        dateOfBirth,
        shippingAddress: data.shippingAddress || null,
        shippingCity: data.shippingCity || null,
        shippingPostalCode: data.shippingPostalCode || null,
        shippingCountry: data.shippingCountry || null,
      },
    });
    await tx.customerAccountLog.create({
      data: {
        customerId: customer.id,
        event: 'PROFILE_UPDATED',
        detail: 'Profile details updated',
        phone: current.phone,
      },
    });
  });
  return NextResponse.json({ ok: true });
}
