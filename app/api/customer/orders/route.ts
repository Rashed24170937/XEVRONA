import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { getCustomer, normalizeEmail } from '@/lib/customer-auth';

export async function GET() {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });

  // Orders are linked to the checkout email in the existing schema (not customer IDs).
  const orders = await prisma.order.findMany({
    where: { email: { equals: normalizeEmail(customer.email), mode: 'insensitive' } },
    select: {
      id: true, number: true, name: true, phone: true, address: true, district: true,
      subtotal: true, shipping: true, total: true, status: true, paymentMethod: true,
      paymentStatus: true, courier: true, trackingCode: true, createdAt: true,
      items: { select: { id: true, name: true, image: true, price: true, qty: true } },
    },
    orderBy: { createdAt: 'desc' },
    take: 50,
  });
  return NextResponse.json({ orders });
}
