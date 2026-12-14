import { isTrustedSameOrigin } from '@/lib/request-security';
import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { checkoutSchema, createOrder, OrderError, setOrderStatus } from '@/lib/orders';
import { initSslPayment, sslConfigured } from '@/lib/sslcommerz';

export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const parsed = checkoutSchema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: parsed.error.issues[0]?.message || 'Invalid information' }, { status: 400 });
  }
  if (parsed.data.website) return NextResponse.json({ ok: true, number: 'XVBLOCKED' }); // bot

  try {
    if (parsed.data.paymentMethod === 'SSLCOMMERZ' && !sslConfigured()) {
      throw new OrderError('Online payment is not set up yet');
    }
    const order = await createOrder(parsed.data);

    if (order.paymentMethod === 'SSLCOMMERZ') {
      try {
        const gatewayUrl = await initSslPayment({
          number: order.number,
          total: order.total,
          name: order.name,
          phone: order.phone,
          email: order.email,
          address: order.address,
          district: order.district,
          itemCount: order.items.length,
        });
        return NextResponse.json({ ok: true, number: order.number, accessToken: order.accessToken, gatewayUrl });
      } catch (e) {
        console.error('SSLCommerz init failed', e);
        await setOrderStatus(order.id, 'CANCELLED');
        await prisma.order.update({ where: { id: order.id }, data: { paymentStatus: 'FAILED' } });
        throw new OrderError('The payment gateway is not working right now, please try another method');
      }
    }
    return NextResponse.json({ ok: true, number: order.number, accessToken: order.accessToken });
  } catch (e) {
    if (e instanceof OrderError) return NextResponse.json({ error: e.message }, { status: 400 });
    console.error('checkout failed', e);
    return NextResponse.json({ error: 'Could not complete the order, please try again' }, { status: 500 });
  }
}
