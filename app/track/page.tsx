import { redirect } from 'next/navigation';
import type { Metadata } from 'next';
import { prisma } from '@/lib/prisma';
import { normalizePhone } from '@/lib/format';
import crypto from 'crypto';

export const metadata: Metadata = { title: 'Track Your Order' };

export default async function Track({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const sp = await searchParams;
  let error = '';
  if (sp.number && sp.phone) {
    const phone = normalizePhone(sp.phone);
    const order = phone ? await prisma.order.findFirst({ where: { number: sp.number.trim().toUpperCase(), phone } }) : null;
    if (order) {
      const accessToken = order.accessToken || crypto.randomBytes(32).toString('hex');
      if (!order.accessToken) await prisma.order.update({ where: { id: order.id }, data: { accessToken } });
      redirect(`/order/${order.number}?token=${accessToken}`);
    }
    error = 'Order number or mobile number did not match.';
  }
  return (
    <div className="form-card">
      <h1>Track Your Order</h1>
      <p className="muted">Enter your order number and the mobile number you used to place the order.</p>
      <form action="/track">
        <input className="field" name="number" placeholder="Order number (XV…)" defaultValue={sp.number} required />
        <input className="field" name="phone" placeholder="Mobile number" defaultValue={sp.phone} required />
        {error && <p className="form-error">{error}</p>}
        <button className="button button-dark" style={{ width: '100%' }}>Track</button>
      </form>
    </div>
  );
}
