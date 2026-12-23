import Link from 'next/link';
import { notFound } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { taka, fmtDate, METHOD_LABEL, STATUS_LABEL, PAY_STATUS_LABEL } from '@/lib/format';

export const metadata = { title: 'Order Invoice', robots: { index: false } };

export default async function OrderInvoice({ params }: { params: Promise<{ id: string }> }) {
  await requireStaff('admin');
  const { id } = await params;
  const order = await prisma.order.findUnique({ where: { id }, include: { items: true } });
  if (!order) notFound();

  return (
    <main style={{ maxWidth: 900, margin: '32px auto', padding: 24, color: '#172b3a', background: '#fff', fontFamily: 'Arial, sans-serif' }}>
      <div className="no-print" style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 24 }}>
        <Link href={`/admin/orders/${order.id}`}>← Back to order</Link>
        <button type="button" onClick={undefined as never} style={{ display: 'none' }}>Print</button>
        <a href="#" onClick={undefined as never} style={{ display: 'none' }}>Print</a>
      </div>
      <header style={{ display: 'flex', justifyContent: 'space-between', gap: 24, borderBottom: '2px solid #102A43', paddingBottom: 20 }}>
        <div><h1 style={{ margin: 0, letterSpacing: 2 }}>XEVRONA</h1><p style={{ margin: '6px 0', color: '#526579' }}>Order Invoice</p></div>
        <div style={{ textAlign: 'right' }}><h2 style={{ margin: 0 }}>INVOICE</h2><b>{order.number}</b><p>{fmtDate(order.createdAt)}</p></div>
      </header>
      <section style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 24, margin: '26px 0' }}>
        <div><b>Bill To</b><p>{order.name}<br />{order.phone}<br />{order.email || ''}<br />{order.address}, {order.district}</p></div>
        <div><b>Payment & Delivery</b><p>Payment: {METHOD_LABEL[order.paymentMethod]}<br />Payment status: {PAY_STATUS_LABEL[order.paymentStatus]}<br />Order status: {STATUS_LABEL[order.status]}<br />Courier: {order.courier || 'Not assigned'}<br />Tracking: {order.trackingCode || '—'}</p></div>
      </section>
      <table style={{ width: '100%', borderCollapse: 'collapse' }}>
        <thead><tr style={{ background: '#f2eee7' }}>{['Item','Unit Price','Qty','Amount'].map((h) => <th key={h} style={{ padding: 12, textAlign: 'left', borderBottom: '1px solid #d9d2c8' }}>{h}</th>)}</tr></thead>
        <tbody>{order.items.map((item) => <tr key={item.id}><td style={{ padding: 12, borderBottom: '1px solid #e7e2da' }}>{item.name}</td><td style={{ padding: 12, borderBottom: '1px solid #e7e2da' }}>{taka(item.price)}</td><td style={{ padding: 12, borderBottom: '1px solid #e7e2da' }}>{item.qty}</td><td style={{ padding: 12, borderBottom: '1px solid #e7e2da' }}>{taka(item.price * item.qty)}</td></tr>)}</tbody>
      </table>
      <div style={{ width: 280, marginLeft: 'auto', marginTop: 20 }}>
        <p style={{ display: 'flex', justifyContent: 'space-between' }}>Subtotal <b>{taka(order.subtotal)}</b></p>
        <p style={{ display: 'flex', justifyContent: 'space-between' }}>Delivery <b>{taka(order.shipping)}</b></p>
        <h2 style={{ display: 'flex', justifyContent: 'space-between', borderTop: '2px solid #102A43', paddingTop: 12 }}>Total <span>{taka(order.total)}</span></h2>
      </div>
      {order.note && <p><b>Customer note:</b> {order.note}</p>}
      <footer style={{ marginTop: 48, paddingTop: 16, borderTop: '1px solid #ddd', textAlign: 'center', color: '#667' }}>Thank you for shopping with XEVRONA.</footer>
      <div className="no-print" style={{ marginTop: 24, textAlign: 'right' }}><button type="button" style={{ padding: '10px 20px', background: '#102A43', color: 'white', border: 0, borderRadius: 6, cursor: 'pointer' }} onClick={() => {}}>Print / Save PDF</button></div>
      <script />
      <style>{'@media print { .no-print { display:none !important; } body { margin:0; } }'}</style>
    </main>
  );
}
