import { NextResponse } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getCustomer } from '@/lib/customer-auth';

const schema = z.object({
  label: z.string().trim().min(1).max(40),
  recipient: z.string().trim().min(2).max(80),
  phone: z.string().trim().min(6).max(30),
  address: z.string().trim().min(5).max(500),
  district: z.string().trim().min(2).max(100),
  postalCode: z.string().trim().max(20).optional().nullable(),
  country: z.string().trim().min(2).max(100),
  latitude: z.number().min(-90).max(90).optional().nullable(),
  longitude: z.number().min(-180).max(180).optional().nullable(),
  isDefault: z.boolean().optional(),
});

export async function GET() {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  const addresses = await prisma.customerAddress.findMany({ where: { customerId: customer.id }, orderBy: [{ isDefault: 'desc' }, { updatedAt: 'desc' }] });
  return NextResponse.json({ addresses });
}

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  const parsed = schema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) return NextResponse.json({ error: 'Please check all required address details.' }, { status: 400 });
  const d = parsed.data;
  const address = await prisma.$transaction(async tx => {
    const count = await tx.customerAddress.count({ where: { customerId: customer.id } });
    if (count >= 20) throw new Error('You can save up to 20 addresses.');
    const makeDefault = Boolean(d.isDefault) || count === 0;
    if (makeDefault) await tx.customerAddress.updateMany({ where: { customerId: customer.id, isDefault: true }, data: { isDefault: false } });
    return tx.customerAddress.create({ data: { ...d, postalCode: d.postalCode || null, latitude: d.latitude ?? null, longitude: d.longitude ?? null, isDefault: makeDefault, customerId: customer.id } });
  }).catch(e => { throw e; });
  return NextResponse.json({ ok: true, address });
}

export async function PATCH(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  const body = await req.json().catch(() => null);
  const id = typeof body?.id === 'string' ? body.id : '';
  const action = body?.action;
  if (!id) return NextResponse.json({ error: 'Address not found.' }, { status: 400 });
  const existing = await prisma.customerAddress.findFirst({ where: { id, customerId: customer.id } });
  if (!existing) return NextResponse.json({ error: 'Address not found.' }, { status: 404 });
  if (action === 'default') {
    await prisma.$transaction([
      prisma.customerAddress.updateMany({ where: { customerId: customer.id }, data: { isDefault: false } }),
      prisma.customerAddress.update({ where: { id }, data: { isDefault: true } }),
    ]);
    return NextResponse.json({ ok: true });
  }
  if (action === 'delete') {
    await prisma.$transaction(async tx => {
      await tx.customerAddress.delete({ where: { id } });
      if (existing.isDefault) {
        const next = await tx.customerAddress.findFirst({ where: { customerId: customer.id }, orderBy: { updatedAt: 'desc' } });
        if (next) await tx.customerAddress.update({ where: { id: next.id }, data: { isDefault: true } });
      }
    });
    return NextResponse.json({ ok: true });
  }
  const parsed = schema.safeParse(body?.address);
  if (!parsed.success) return NextResponse.json({ error: 'Please check all required address details.' }, { status: 400 });
  const d = parsed.data;
  await prisma.$transaction(async tx => {
    if (d.isDefault) await tx.customerAddress.updateMany({ where: { customerId: customer.id }, data: { isDefault: false } });
    await tx.customerAddress.update({ where: { id }, data: { ...d, postalCode: d.postalCode || null, latitude: d.latitude ?? null, longitude: d.longitude ?? null } });
  });
  return NextResponse.json({ ok: true });
}
