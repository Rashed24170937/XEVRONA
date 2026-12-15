import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { getCustomer, normalizeEmail } from '@/lib/customer-auth';

export const dynamic = 'force-dynamic';

export async function GET() {
  const customer = await getCustomer();
  if (!customer) {
    return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  }

  try {
    // Existing orders are associated with the checkout email in the current schema.
    // Never accept a customer email from the request: scope results to the signed-in session.
    const orders = await prisma.order.findMany({
      where: { email: { equals: normalizeEmail(customer.email), mode: 'insensitive' } },
      select: {
        id: true, number: true, name: true, phone: true, address: true, district: true,
        subtotal: true, shipping: true, total: true, status: true, paymentMethod: true,
        paymentStatus: true, courier: true, trackingCode: true, createdAt: true,
        items: { select: { id: true, name: true, image: true, variantLabel: true, price: true, qty: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
    return NextResponse.json({ orders });
  } catch (error) {
    console.error('Customer order listing failed', error);
    return NextResponse.json({ error: 'Could not load orders.' }, { status: 500 });
  }
}
