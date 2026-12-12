import { NextResponse } from 'next/server';
import { timingSafeEqual } from 'node:crypto';
import { checkoutSchema } from '@/lib/checkout-schema';
import { normalizePhone } from '@/lib/format';
import { prisma } from '@/lib/prisma';
import { getSettings } from '@/lib/settings';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';

function authorized(request: Request) {
  const expected = process.env.TEST_CHECKOUT_TOKEN || '';
  const supplied = request.headers.get('x-test-checkout-token') || '';
  if (!expected || !supplied) return false;
  const a = Buffer.from(expected);
  const b = Buffer.from(supplied);
  return a.length === b.length && timingSafeEqual(a, b);
}

export async function POST(request: Request) {
  // Closed by default. Configure a strong TEST_CHECKOUT_TOKEN to enable this
  // read-only preview endpoint; never reuse a payment-provider secret.
  if (!authorized(request)) {
    return NextResponse.json({ error: 'Test checkout is not enabled' }, {
      status: 404,
      headers: { 'Cache-Control': 'no-store' },
    });
  }

  const parsed = checkoutSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json(
      { error: parsed.error.issues[0]?.message || 'Invalid checkout information' },
      { status: 400, headers: { 'Cache-Control': 'no-store' } },
    );
  }

  const input = parsed.data;
  if (input.website) {
    return NextResponse.json({ ok: true, mode: 'SAFE_PREVIEW' }, {
      headers: { 'Cache-Control': 'no-store' },
    });
  }

  try {
    const settings = await getSettings();
    const enabled: Record<string, boolean> = {
      COD: settings.codEnabled === 'true',
      SSLCOMMERZ: settings.sslEnabled === 'true',
      BKASH: settings.bkashEnabled === 'true',
      NAGAD: settings.nagadEnabled === 'true',
    };
    if (!enabled[input.paymentMethod]) {
      return NextResponse.json({ error: 'Selected payment method is not enabled' }, {
        status: 400, headers: { 'Cache-Control': 'no-store' },
      });
    }

    if (!normalizePhone(input.phone)) {
      return NextResponse.json({ error: 'Enter a valid Bangladesh mobile number' }, {
        status: 400, headers: { 'Cache-Control': 'no-store' },
      });
    }

    if ((input.paymentMethod === 'BKASH' || input.paymentMethod === 'NAGAD') &&
        (!input.trxId || input.trxId.length < 6 || !input.senderNumber)) {
      return NextResponse.json({ error: 'Manual payment requires sender number and transaction ID' }, {
        status: 400, headers: { 'Cache-Control': 'no-store' },
      });
    }

    const quantities = new Map<string, number>();
    for (const item of input.items) {
      quantities.set(item.id, (quantities.get(item.id) || 0) + item.qty);
    }
    const products = await prisma.product.findMany({
      where: { id: { in: [...quantities.keys()] }, active: true },
      select: { id: true, name: true, price: true, stock: true },
    });

    const lines = [...quantities.entries()].map(([id, qty]) => {
      const product = products.find((candidate) => candidate.id === id);
      if (!product) throw new Error('A product in the cart is unavailable');
      if (product.stock < qty) throw new Error(`${product.name} has insufficient stock`);
      return { name: product.name, qty, unitPrice: product.price, lineTotal: product.price * qty };
    });

    const subtotal = lines.reduce((sum, line) => sum + line.lineTotal, 0);
    const freeShipOver = Number(settings.freeShipOver) || 0;
    const shipping = freeShipOver > 0 && subtotal >= freeShipOver
      ? 0
      : Number(input.area === 'INSIDE_DHAKA' ? settings.shipInside : settings.shipOutside) || 0;

    return NextResponse.json({
      ok: true,
      mode: 'SAFE_PREVIEW',
      message: 'Validation successful. No order was created; stock, payment status and notifications were not changed.',
      items: lines,
      subtotal,
      shipping,
      total: subtotal + shipping,
      currency: 'BDT',
      paymentMethod: input.paymentMethod,
      sideEffects: { orderCreated: false, stockChanged: false, paymentRequested: false, emailSent: false },
    }, { headers: { 'Cache-Control': 'no-store' } });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unable to validate checkout';
    return NextResponse.json({ error: message }, {
      status: 400, headers: { 'Cache-Control': 'no-store' },
    });
  }
}
