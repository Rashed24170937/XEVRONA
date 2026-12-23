import crypto from 'crypto';
import { checkoutSchema, type CheckoutInput } from './checkout-schema';
export { checkoutSchema } from './checkout-schema';
import type { OrderStatus } from '@prisma/client';
import { prisma } from './prisma';
import { getCustomer } from './customer-auth';
import { getSettings } from './settings';
import { normalizePhone, taka, METHOD_LABEL, siteUrl } from './format';
import { escapeHtml, mailLayout, sendMail } from './mail';
import { sendMobilePushToCustomer, sendMobilePushToStaff } from './mobile-push';

export class OrderError extends Error {}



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

  const customer = await getCustomer();
  const savedAddress = input.addressId && customer ? await prisma.customerAddress.findFirst({ where: { id: input.addressId, customerId: customer.id } }) : null;
  if (input.addressId && !savedAddress) throw new OrderError('Please select a valid saved delivery address.');
  const delivery = savedAddress ? { name: savedAddress.recipient, phone: savedAddress.phone, address: savedAddress.address, district: savedAddress.district } : input;
  const phone = normalizePhone(delivery.phone);
  if (!phone) throw new OrderError('Enter a valid mobile number (e.g. 01712345678)');

  const isManual = input.paymentMethod === 'BKASH' || input.paymentMethod === 'NAGAD';
  if (isManual && (!input.trxId || input.trxId.length < 6 || !input.senderNumber)) {
    throw new OrderError('Enter the number you sent money from and the Transaction ID');
  }

  // Merge duplicate product + variant combinations.
  const wanted = new Map<string, { id: string; variantId?: string; qty: number }>();
  for (const item of input.items) {
    const key = `${item.id}:${item.variantId || ''}`;
    const current = wanted.get(key);
    wanted.set(key, { id: item.id, variantId: item.variantId, qty: (current?.qty || 0) + item.qty });
  }

  const productIds = [...new Set([...wanted.values()].map((item) => item.id))];
  const products = await prisma.product.findMany({
    where: { id: { in: productIds }, active: true },
    include: { variants: true },
  });
  const lines = [...wanted.values()].map(({ id, variantId, qty }) => {
    const p = products.find((product) => product.id === id);
    if (!p) throw new OrderError('A product in your cart is no longer available. Please refresh your cart.');
    const variant = variantId ? p.variants.find((item) => item.id === variantId) : null;
    if (variantId && !variant) throw new OrderError(`A selected option for "${p.name}" is no longer available. Please refresh your cart.`);
    const availableStock = variant ? variant.stock : p.stock;
    if (availableStock < qty) throw new OrderError(`"${p.name}" has only ${availableStock} in stock for the selected option`);
    const variantLabel = variant ? [variant.color, variant.size].filter(Boolean).join(' / ') : null;
    return { p, variant, variantLabel, price: variant?.price ?? p.price, qty };
  });

  const subtotal = lines.reduce((sum, line) => sum + line.price * line.qty, 0);
  const freeOver = Number(s.freeShipOver) || 0;
  const shipping =
    freeOver > 0 && subtotal >= freeOver
      ? 0
      : Number(input.area === 'INSIDE_DHAKA' ? s.shipInside : s.shipOutside) || 0;
  const total = subtotal + shipping;

  const number = orderNumber();
  const order = await prisma.$transaction(async (tx) => {
    for (const { p, variant, qty } of lines) {
      const productStock = await tx.product.updateMany({ where: { id: p.id, stock: { gte: qty } }, data: { stock: { decrement: qty } } });
      if (productStock.count === 0) throw new OrderError(`"${p.name}" is out of stock`);
      const afterProduct = await tx.product.findUnique({ where: { id: p.id }, select: { stock: true } });
      const stockAfter = afterProduct?.stock ?? Math.max(0, p.stock - qty);
      await tx.inventoryMovement.create({ data: {
        productId: p.id, productName: p.name, movementType: 'SALE', quantityDelta: -qty,
        stockBefore: stockAfter + qty, stockAfter, reason: 'Order stock deduction',
        reference: number,
      } });
      if (variant) {
        const variantStock = await tx.productVariant.updateMany({ where: { id: variant.id, stock: { gte: qty } }, data: { stock: { decrement: qty } } });
        if (variantStock.count === 0) throw new OrderError(`"${p.name}" option is out of stock`);
        const afterVariant = await tx.productVariant.findUnique({ where: { id: variant.id }, select: { stock: true } });
        const variantStockAfter = afterVariant?.stock ?? Math.max(0, variant.stock - qty);
        await tx.inventoryMovement.create({ data: {
          productId: p.id, productName: p.name, variantLabel: [variant.color, variant.size].filter(Boolean).join(' / '),
          movementType: 'SALE_VARIANT', quantityDelta: -qty, stockBefore: variantStockAfter + qty, stockAfter: variantStockAfter,
          reason: 'Order variant stock deduction', reference: number,
        } });
      }
    }
    return tx.order.create({
      data: {
        number,
        accessToken: crypto.randomBytes(32).toString('hex'),
        customerId: customer?.id ?? null,
        name: delivery.name,
        phone,
        email: input.email || null,
        address: delivery.address,
        district: delivery.district,
        area: input.area,
        note: input.note || null,
        subtotal,
        shipping,
        total,
        paymentMethod: input.paymentMethod,
        trxId: isManual ? input.trxId : null,
        senderNumber: isManual ? input.senderNumber : null,
        items: {
          create: lines.map(({ p, variant, variantLabel, price, qty }) => ({
            productId: p.id,
            variantId: variant?.id,
            variantLabel,
            name: p.name,
            image: variant?.image || p.images[0] || null,
            price,
            unitCost: variant ? p.purchaseCost : p.purchaseCost,
            costRecorded: true,
            qty,
          })),
        },
      },
      include: { items: true },
    });
  });

  void notifyOrder(order).catch((e) => console.error('order mail failed', e));
  void sendMobilePushToStaff('New XEVRONA order', `Order ${order.number} has been placed.`, {
    type: 'new_order', orderNumber: order.number,
  });
  if (customer) {
    void sendMobilePushToCustomer(customer.id, 'Order received', `Your order ${order.number} has been received.`, {
      type: 'order_created', orderNumber: order.number,
    });
  }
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
      for (const i of o.items) {
        if (i.productId) {
          const p = await tx.product.update({ where: { id: i.productId }, data: { stock: { increment: i.qty } } });
          await tx.inventoryMovement.create({ data: {
            productId: p.id, productName: i.name, movementType: 'ORDER_RESTOCK', quantityDelta: i.qty,
            stockBefore: p.stock - i.qty, stockAfter: p.stock, reason: 'Order cancelled or returned',
            reference: o.number,
          } });
        }
        if (i.variantId) {
          const v = await tx.productVariant.update({ where: { id: i.variantId }, data: { stock: { increment: i.qty } } });
          await tx.inventoryMovement.create({ data: {
            productId: i.productId, productName: i.name, variantLabel: i.variantLabel,
            movementType: 'VARIANT_RESTOCK', quantityDelta: i.qty, stockBefore: v.stock - i.qty, stockAfter: v.stock,
            reason: 'Order cancelled or returned', reference: o.number,
          } });
        }
      }
    }
    if (isDead(o.status) && !isDead(next)) {
      for (const i of o.items) {
        if (!i.productId) continue;
        const before = await tx.product.findUnique({ where: { id: i.productId }, select: { stock: true } });
        const restored = await tx.product.updateMany({ where: { id: i.productId, stock: { gte: i.qty } }, data: { stock: { decrement: i.qty } } });
        if (restored.count !== 1) throw new OrderError(`Not enough stock to reactivate order item: ${i.name}`);
        if (before) await tx.inventoryMovement.create({ data: {
          productId: i.productId, productName: i.name, movementType: 'ORDER_REACTIVATED', quantityDelta: -i.qty,
          stockBefore: before.stock, stockAfter: before.stock - i.qty, reason: 'Cancelled order reactivated', reference: o.number,
        } });
        if (i.variantId) {
          const variantBefore = await tx.productVariant.findUnique({ where: { id: i.variantId }, select: { stock: true } });
          const variantRestored = await tx.productVariant.updateMany({ where: { id: i.variantId, stock: { gte: i.qty } }, data: { stock: { decrement: i.qty } } });
          if (variantRestored.count !== 1) throw new OrderError(`Not enough variant stock to reactivate order item: ${i.name}`);
          if (variantBefore) await tx.inventoryMovement.create({ data: {
            productId: i.productId, productName: i.name, variantLabel: i.variantLabel,
            movementType: 'VARIANT_REACTIVATED', quantityDelta: -i.qty, stockBefore: variantBefore.stock, stockAfter: variantBefore.stock - i.qty,
            reason: 'Cancelled order reactivated', reference: o.number,
          } });
        }
      }
    }
    const data: { status: OrderStatus; paymentStatus?: 'PAID' } = { status: next };
    if (next === 'DELIVERED' && o.paymentMethod === 'COD') data.paymentStatus = 'PAID';
    const changed = await tx.order.updateMany({ where: { id: orderId, status: o.status }, data });
    if (changed.count !== 1) throw new OrderError('Order status changed concurrently. Refresh and try again.');
  });
}
