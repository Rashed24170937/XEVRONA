import Link from 'next/link';
import { notFound } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { requireAdminPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill } from '@/components/admin/ui';
import { updateOrder } from '@/app/actions/admin';
import { METHOD_LABEL, PAY_STATUS_LABEL, STATUS_LABEL, fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'Order Details', robots: { index: false } };

export default async function OrderDetail({ params }: { params: Promise<{ id: string }> }) {
  const staff = await requireAdminPermission('canReadOrders');
  const { id } = await params;
  const o = await prisma.order.findUnique({ where: { id }, include: { items: true } });
  if (!o) notFound();
  const manual = o.paymentMethod === 'BKASH' || o.paymentMethod === 'NAGAD';

  return (
    <AdminShell staff={staff} portal="admin" title={`Order ${o.number}`}>
      <div style={{ marginBottom: 14 }}><Link href={`/admin/orders/${o.id}/invoice`} className="button button-outline sm">View / Print Invoice</Link></div>
      <div className="grid-2 uneven">
        <div className="stack">
          <Panel title="Products">
            <table className="tbl"><tbody>
              {o.items.map((i) => <tr key={i.id}><td className="prod-cell">{i.image ? <img src={i.image} alt="" /> : <i />}<span>{i.name}</span></td><td>{taka(i.price)} × {i.qty}</td><td><b>{taka(i.price * i.qty)}</b></td></tr>)}
              <tr><td colSpan={2}>Subtotal</td><td>{taka(o.subtotal)}</td></tr>
              <tr><td colSpan={2}>Delivery Charge</td><td>{taka(o.shipping)}</td></tr>
              <tr><td colSpan={2}><b>Total ({o.paymentMethod === 'COD' ? 'collect cash' : METHOD_LABEL[o.paymentMethod]})</b></td><td><b>{taka(o.total)}</b></td></tr>
            </tbody></table>
          </Panel>
          <Panel title="Customer & Address">
            <div className="kv"><span>Name</span><b>{o.name}</b><span>Mobile</span><b><a href={`tel:${o.phone}`}>{o.phone}</a></b>{o.email && <><span>Email</span><b>{o.email}</b></>}<span>Address</span><b>{o.address}, {o.district}</b><span>Area</span><b>{o.area === 'INSIDE_DHAKA' ? 'Inside Dhaka' : 'Outside Dhaka'}</b>{o.note && <><span>Note</span><b>{o.note}</b></>}<span>Order time</span><b>{fmtDate(o.createdAt)}</b></div>
          </Panel>
          {(manual || o.gatewayRef) && (
            <Panel title="Payment Verification">
              <div className="kv">
                {manual && <><span>Sender's number</span><b>{o.senderNumber}</b><span>Transaction ID</span><b>{o.trxId}</b></>}
                {o.gatewayRef && <><span>Gateway reference</span><b>{o.gatewayRef}</b></>}
              </div>
              {manual && <p className="muted pad">bKash/Nagad app: match the TrxID and amount, then set the payment status below to “Paid”.</p>}
            </Panel>
          )}
        </div>
        {staff.canManageOrders ? (<Panel title="Manage Order">
          <p style={{ marginBottom: 12 }}><Pill code={o.status} label={STATUS_LABEL[o.status]} /> <Pill code={o.paymentStatus} label={PAY_STATUS_LABEL[o.paymentStatus]} /></p>
          <form action={updateOrder} className="stack">
            <input type="hidden" name="id" value={o.id} />
            <label><span className="lbl">Order Status</span><select className="field" name="status" defaultValue={o.status}>{Object.entries(STATUS_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></label>
            <label><span className="lbl">Payment Status</span><select className="field" name="paymentStatus" defaultValue={o.paymentStatus}>{Object.entries(PAY_STATUS_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></label>
            <label><span className="lbl">Courier (Pathao, Steadfast, RedX…)</span><input className="field" name="courier" defaultValue={o.courier || ''} /></label>
            <label><span className="lbl">Tracking code</span><input className="field" name="trackingCode" defaultValue={o.trackingCode || ''} /></label>
            <label><span className="lbl">Admin note (not visible to customer)</span><textarea className="field" name="adminNote" rows={3} defaultValue={o.adminNote || ''} /></label>
            <button className="button button-dark">Update</button>
            <p className="muted">Stock is restored automatically on cancel/return. When a Cash on Delivery order is marked “Delivered”, payment is set to “Paid” automatically.</p>
          </form>
          <Link href="/admin/orders" className="text-link" style={{ display: 'inline-block', marginTop: 14 }}>← All Orders</Link>
        </Panel>) : (
          <Panel title="Order Access"><p className="muted">You have view-only access. Ask the Super Admin to grant order management permission if you need to update orders or payments.</p></Panel>
        )}
      </div>
    </AdminShell>
  );
}
