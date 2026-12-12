import crypto from 'crypto';
import { z } from 'zod';
import type { OrderStatus } from '@prisma/client';
import { prisma } from './prisma';
import { getSettings } from './settings';
import { normalizePhone, taka, METHOD_LABEL, siteUrl } from './format';
import { escapeHtml, mailLayout, sendMail } from './mail';

export class OrderError extends Error {}

export const checkoutSchema = z.object({
  acceptedTerms: z.literal(true, { errorMap: () => ({ message: 'Please accept the Terms & Conditions before placing your order.' }) }),
  items: z.array(z.object({ id: z.string(), qty: z.number().int().min(1).max(20) })).min(1).max(30),
  name: z.string().trim().min(2, 'Enter your name').max(80),
  phone: z.string().trim(),
  email: z.string().trim().email('Invalid email').optional().or(z.literal('')),
  address: z.string().trim().min(8, 'Enter the full address').max(300),
  district: z.string().trim().min(2, 'Enter the district').max(60),
  area: z.enum(['INSIDE_DHAKA', 'OUTSIDE_DHAKA']),
  note: z.string().trim().max(300).optional(),
  paymentMethod: z.enum(['COD', 'SSLCOMMERZ', 'BKASH', 'NAGAD']),
  trxId: z.string().trim().max(40).optional(),
  senderNumber: z.string().trim().max(20).optional(),
  website: z.string().optional(), // honeypot: bots fill this in
});
export type CheckoutInput = z.infer<typeof checkoutSchema>;

const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
function orderNumber() {
  const bytes = crypto.randomBytes(8);
  return 'XV' + Array.from(bytes, (b) => ALPHABET[b % ALPHABET.length]).join('');
}

export async function createOrder(input: CheckoutInput) {
  const s = await getSettings();

  const enabled: Record<string, boolean> = {
    COD: s.codEnabled === 'true',
    SSLCOMMERZ: s.sslEnabled === 'true',
    BKASH: s.bkashEnabled === 'true',
    NAGAD: s.nagadEnabled === 'true',
  };
  if (!enabled[input.paymentMethod]) throw new OrderError('This payment method is not available right now');

  const phone = normalizePhone(input.phone);
  if (!phone) throw new OrderError('Enter a valid mobile number (e.g. 01712345678)');

  const isManual = input.paymentMethod === 'BKASH' || input.paymentMethod === 'NAGAD';
  if (isManual && (!input.trxId || input.trxId.length < 6 || !input.senderNumber)) {
    throw new OrderError('Enter the number you sent money from and the Transaction ID');
  }

  // If the same product appears twice, merge them
  const wanted = new Map<string, number>();
  for (const i of input.items) wanted.set(i.id, (wanted.get(i.id) || 0) + i.qty);

  const products = await prisma.product.findMany({ where: { id: { in: [...wanted.keys()] }, active: true } });
  const lines = [...wanted.entries()].map(([id, qty]) => {
    const p = products.find((x) => x.id === id);
    if (!p) throw new OrderError('A product in your cart is no longer available. Please refresh your cart.');
    if (p.stock < qty) throw new OrderError(`"${p.name}" has only ${p.stock} in stock`);
    return { p, qty };
  });

  const subtotal = lines.reduce((sum, l) => sum + l.p.price * l.qty, 0);
  const freeOver = Number(s.freeShipOver) || 0;
  const shipping =
    freeOver > 0 && subtotal >= freeOver
      ? 0
      : Number(input.area === 'INSIDE_DHAKA' ? s.shipInside : s.shipOutside) || 0;
  const total = subtotal + shipping;

  const order = await prisma.$transaction(async (tx) => {
    for (const { p, qty } of lines) {
      const r = await tx.product.updateMany({ where: { id: p.id, stock: { gte: qty } }, data: { stock: { decrement: qty } } });
      if (r.count === 0) throw new OrderError(`"${p.name}" is out of stock`);
    }
    return tx.order.create({
      data: {
        number: orderNumber(),
        accessToken: crypto.randomBytes(32).toString('hex'),
        name: input.name,
        phone,
        email: input.email || null,
        address: input.address,
        district: input.district,
        area: input.area,
        note: input.note || null,
        subtotal,
        shipping,
        total,
        paymentMethod: input.paymentMethod,
        trxId: isManual ? input.trxId : null,
        senderNumber: isManual ? input.senderNumber : null,
        items: {
          create: lines.map(({ p, qty }) => ({
            productId: p.id,
            name: p.name,
            image: p.images[0] || null,
            price: p.price,
            qty,
          })),
        },
      },
      include: { items: true },
    });
  });

  void notifyOrder(order).catch((e) => console.error('order mail failed', e));
  return order;
}

type OrderWithItems = Awaited<ReturnType<typeof createOrder>>;

async function notifyOrder(o: OrderWithItems) {
  const rows = o.items.map((i) => `<li>${escapeHtml(i.name)} × ${i.qty} — ${taka(i.price * i.qty)}</li>`).join('');
  const summary = `<ul style="padding-left:18px">${rows}</ul>
    <p>Subtotal: ${taka(o.subtotal)}<br>Delivery charge: ${taka(o.shipping)}<br><b>Total: ${taka(o.total)}</b><br>
    Payment: ${METHOD_LABEL[o.paymentMethod]}</p>`;

  if (o.email) {
    await sendMail({
      to: o.email,
      subject: `Order confirmation ${o.number}`,
      html: mailLayout('Thank you, we received your order', `<p>Order number: <b>${escapeHtml(o.number)}</b></p>${summary}<p>Delivery address: ${escapeHtml(o.address)}, ${escapeHtml(o.district)}</p><p><a href="${siteUrl()}/order/${encodeURIComponent(o.number)}?token=${encodeURIComponent(o.accessToken || '')}">View your order securely</a></p>`),
    });
  }
  const notify = (process.env.ORDER_NOTIFY_EMAIL || '').split(',').map((x) => x.trim()).filter(Boolean);
  if (notify.length) {
    await sendMail({
      to: notify,
      subject: `New order ${o.number} — ${taka(o.total)}`,
      html: mailLayout('New order received', `<p>${escapeHtml(o.name)} · ${escapeHtml(o.phone)}<br>${escapeHtml(o.address)}, ${escapeHtml(o.district)}</p>${summary}${o.trxId ? `<p>TrxID: ${escapeHtml(o.trxId)} (sent from: ${escapeHtml(o.senderNumber)})</p>` : ''}`),
    });
  }
}

const isDead = (s: OrderStatus) => s === 'CANCELLED' || s === 'RETURNED';

// Stock is automatically restored/reduced when the status changes
export async function setOrderStatus(orderId: string, next: OrderStatus) {
  await prisma.$transaction(async (tx) => {
    const o = await tx.order.findUnique({ where: { id: orderId }, include: { items: true } });
    if (!o || o.status === next) return;

    if (!isDead(o.status) && isDead(next)) {
      for (const i of o.items) if (i.productId) await tx.product.update({ where: { id: i.productId }, data: { stock: { increment: i.qty } } });
    }
    if (isDead(o.status) && !isDead(next)) {
      for (const i of o.items) {
        if (!i.productId) continue;
        const restored = await tx.product.updateMany({ where: { id: i.productId, stock: { gte: i.qty } }, data: { stock: { decrement: i.qty } } });
        if (restored.count !== 1) throw new OrderError(`Not enough stock to reactivate order item: ${i.name}`);
      }
    }
    const data: { status: OrderStatus; paymentStatus?: 'PAID' } = { status: next };
    if (next === 'DELIVERED' && o.paymentMethod === 'COD') data.paymentStatus = 'PAID';
    const changed = await tx.order.updateMany({ where: { id: orderId, status: o.status }, data });
    if (changed.count !== 1) throw new OrderError('Order status changed concurrently. Refresh and try again.');
  });
}
