import Link from 'next/link';
import { LocaleText } from '@/components/locale-text';
import { notFound } from 'next/navigation';
import type { Metadata } from 'next';
import { prisma } from '@/lib/prisma';
import { METHOD_LABEL, PAY_STATUS_LABEL, STATUS_LABEL, STATUS_TONE, fmtDate, taka } from '@/lib/format';
import { ClearCart } from '@/components/clear-cart';

export const metadata: Metadata = { title: 'Order Status', robots: { index: false } };

const STEPS = ['PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPED', 'DELIVERED'];

export default async function OrderPage({ params, searchParams }: { params: Promise<{ number: string }>; searchParams: Promise<{ token?: string }> }) {
  const [{ number }, { token }] = await Promise.all([params, searchParams]);
  const o = await prisma.order.findUnique({ where: { number }, include: { items: true } });
  if (!o || !o.accessToken || !token || token.length !== 64 || token !== o.accessToken) notFound();

  const failed = o.paymentStatus === 'FAILED' || o.status === 'CANCELLED' || o.status === 'RETURNED';
  const idx = STEPS.indexOf(o.status);

  return (
    <div className="page-shell" style={{ maxWidth: 760 }}>
      {!failed && <ClearCart />}
      <div className="order-head">
        <div className="section-kicker">{failed ? <LocaleText>Order not completed</LocaleText> : <LocaleText>Thank you! We received your order</LocaleText>}</div>
        <h1 className="page-title" style={{ marginBottom: 6 }}>#{o.number}</h1>
        <p className="muted">{fmtDate(o.createdAt)}</p>
      </div>

      {failed ? (
        <p className="form-error">This order is <LocaleText>{STATUS_LABEL[o.status]}</LocaleText>{o.paymentStatus === 'FAILED' ? ' (payment was unsuccessful)' : ''}. <Link href="/shop"><u><LocaleText>Order again</LocaleText></u></Link> <LocaleText>or contact us.</LocaleText></p>
      ) : (
        <div className="timeline">
          {STEPS.map((s, i) => <div key={s} className={i <= idx ? 'done' : ''}><i /><LocaleText>{STATUS_LABEL[s]}</LocaleText></div>)}
        </div>
      )}

      <div className="order-box">
        {o.items.map((i) => <div className="sum-row" key={i.id}><span>{i.name} × {i.qty}</span><b>{taka(i.price * i.qty)}</b></div>)}
        <div className="sum-row"><span><LocaleText>Delivery Charge</LocaleText></span><b>{o.shipping === 0 ? 'Free' : taka(o.shipping)}</b></div>
        <div className="sum-row total"><span>Total</span><b>{taka(o.total)}</b></div>
      </div>

      <div className="order-box">
        <div className="sum-row"><span><LocaleText>Payment Method</LocaleText></span><b><LocaleText>{METHOD_LABEL[o.paymentMethod]}</LocaleText></b></div>
        <div className="sum-row"><span><LocaleText>Payment Status</LocaleText></span><b className={`pill ${STATUS_TONE[o.paymentStatus]}`}><LocaleText>{PAY_STATUS_LABEL[o.paymentStatus]}</LocaleText></b></div>
        {(o.paymentMethod === 'BKASH' || o.paymentMethod === 'NAGAD') && o.paymentStatus === 'UNPAID' && <p className="muted"><LocaleText>Your Transaction ID is being verified. You will be notified once it is confirmed.</LocaleText></p>}
        {o.trackingCode && <div className="sum-row"><span>{o.courier || 'Courier'} Tracking</span><b>{o.trackingCode}</b></div>}
      </div>
      <Link href="/shop" className="text-link">← <LocaleText>Continue Shopping</LocaleText></Link>
    </div>
  );
}
