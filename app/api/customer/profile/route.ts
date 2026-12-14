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
  if (!customer) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  return NextResponse.json({
    name: customer.name,
    email: customer.email,
    image: customer.image,
    phone: customer.phone,
    gender: customer.gender,
    dateOfBirth: customer.dateOfBirth?.toISOString().slice(0, 10) || '',
    shippingAddress: customer.shippingAddress,
    shippingCity: customer.shippingCity,
    shippingPostalCode: customer.shippingPostalCode,
    shippingCountry: customer.shippingCountry || 'Bangladesh',
    twoFactorEnabled: customer.twoFactorEnabled,
  });
}

export async function PATCH(req: Request) {
  const customer = await getCustomer();
  if (!customer) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Please check your profile details.' }, { status: 400 });
  }

  const data = parsed.data;
  await prisma.customer.update({
    where: { id: customer.id },
    data: {
      name: data.name,
      phone: data.phone || null,
      gender: data.gender || null,
      dateOfBirth: data.dateOfBirth ? new Date(data.dateOfBirth) : null,
      shippingAddress: data.shippingAddress || null,
      shippingCity: data.shippingCity || null,
      shippingPostalCode: data.shippingPostalCode || null,
      shippingCountry: data.shippingCountry || null,
    },
  });

  return NextResponse.json({ ok: true });
}
