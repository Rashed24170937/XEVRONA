import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { fmtDate, METHOD_LABEL, PAY_STATUS_LABEL, STATUS_LABEL, taka } from '@/lib/format';

export const metadata = { title: 'Customer Details', robots: { index: false } };

export default async function CustomerDetail({ params }: { params: Promise<{ id: string }> }) {
  const staff = await requireStaff('admin');
  const { id: phone } = await params;
  const eligibleOrderWhere = { phone, status: { notIn: ['CANCELLED', 'RETURNED'] as const } };
  const [customer, orders, orderSummary] = await Promise.all([
    prisma.customer.findFirst({
      where: { phone },
      include: { addresses: { orderBy: [{ isDefault: 'desc' }, { updatedAt: 'desc' }] }, accountLogs: { orderBy: { createdAt: 'desc' }, take: 20 } },
    }),
    prisma.order.findMany({
      where: { phone },
      include: { items: true },
      orderBy: { createdAt: 'desc' },
      take: 100,
    }),
    prisma.order.aggregate({
      where: eligibleOrderWhere,
      _count: { _all: true },
      _sum: { total: true },
    }),
  ]);

  const eligibleOrderCount = orderSummary._count._all;
  const totalOrderValue = orderSummary._sum.total || 0;
  const latestOrder = orders[0];

  return (
    <AdminShell staff={staff} portal="admin" title="Customer Details">
      <div style={{ marginBottom: 14 }}><Link href="/admin/customers" className="button button-outline sm">← All Customers</Link></div>
      <div className="grid-2 uneven">
        <div className="stack">
          <Panel title="Customer Profile">
            <div className="kv">
              <span>Name</span><b>{customer?.name || latestOrder?.name || 'Guest customer'}</b>
              <span>Mobile</span><b><a href={`tel:${phone}`}>{phone}</a></b>
              {customer?.email && <><span>Email</span><b><a href={`mailto:${customer.email}`}>{customer.email}</a></b></>}
              {customer?.xevronaId && <><span>XEVRONA ID</span><b>XV-{String(customer.xevronaId).padStart(6, '0')}</b></>}
              <span>Account</span><b>{customer ? 'Registered customer' : 'Guest checkout'}</b>
              {customer?.createdAt && <><span>Joined</span><b>{fmtDate(customer.createdAt)}</b></>}
              <span>Total orders</span><b>{orders.length}</b>
              <span>Non-cancelled orders</span><b>{eligibleOrderCount}</b>
              <span>Total order value</span><b>{taka(totalOrderValue)}</b>
              {latestOrder && <><span>Last order</span><b>{fmtDate(latestOrder.createdAt)}</b></>}
            </div>
          </Panel>
          {customer && (
            <Panel title="Saved Addresses">
              {customer.addresses.length ? customer.addresses.map((address) => (
                <div key={address.id} className="kv" style={{ padding: '10px 0', borderBottom: '1px solid var(--line, #e5e7eb)' }}>
                  <span>{address.label}{address.isDefault ? ' · Default' : ''}</span>
                  <b>{address.recipient} · {address.phone}<br />{address.address}, {address.district}{address.postalCode ? ` · ${address.postalCode}` : ''}, {address.country}</b>
                </div>
              )) : <p className="muted">No saved addresses.</p>}
            </Panel>
          )}
          {customer && (
            <Panel title="Recent Account Activity">
              {customer.accountLogs.length ? <div className="stack">{customer.accountLogs.map((log) => (
                <div key={log.id}><b>{log.event.replace(/_/g, ' ')}</b><small className="muted" style={{ display: 'block' }}>{log.detail || log.phone || '—'} · {fmtDate(log.createdAt)}</small></div>
              ))}</div> : <p className="muted">No account activity recorded.</p>}
            </Panel>
          )}
        </div>
        <Panel title={`Order History (${orders.length}${eligibleOrderCount > orders.length ? ` · ${eligibleOrderCount} eligible total` : ""})`}>
          {orders.length ? <div className="stack">
            {orders.map((order) => (
              <div key={order.id} style={{ padding: '12px 0', borderBottom: '1px solid var(--line, #e5e7eb)' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', gap: 12, flexWrap: 'wrap' }}>
                  <Link href={`/admin/orders/${order.id}`}><b>{order.number}</b></Link>
                  <b>{taka(order.total)}</b>
                </div>
                <small className="muted">{fmtDate(order.createdAt)} · {STATUS_LABEL[order.status] || order.status} · {METHOD_LABEL[order.paymentMethod] || order.paymentMethod} · {PAY_STATUS_LABEL[order.paymentStatus] || order.paymentStatus}</small>
                <div style={{ marginTop: 8 }}>{order.items.map((item) => (
                  <div key={item.id} style={{ display: 'flex', justifyContent: 'space-between', gap: 10, fontSize: 13 }}>
                    <span>{item.name}{item.variantLabel ? ` · ${item.variantLabel}` : ''} × {item.qty}</span>
                    <span>{taka(item.price * item.qty)}</span>
                  </div>
                ))}</div>
                <small className="muted" style={{ display: 'block', marginTop: 6 }}>{order.address}, {order.district}</small>
              </div>
            ))}
          </div> : <p className="muted">No orders found for this customer.</p>}
        </Panel>
      </div>
    </AdminShell>
  );
}
