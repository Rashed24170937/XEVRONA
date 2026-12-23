import Link from 'next/link';
import type { OrderStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { requireAdminPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill } from '@/components/admin/ui';
import { METHOD_LABEL, PAY_STATUS_LABEL, STATUS_LABEL, fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'Orders', robots: { index: false } };

export default async function Orders({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const staff = await requireAdminPermission('canReadOrders');
  const sp = await searchParams;
  const status = sp.status && sp.status in STATUS_LABEL ? (sp.status as OrderStatus) : undefined;
  const q = sp.q?.trim();
  const orders = await prisma.order.findMany({
    where: {
      ...(status ? { status } : {}),
      ...(q ? { OR: [{ number: { contains: q.toUpperCase() } }, { phone: { contains: q } }, { name: { contains: q, mode: 'insensitive' } }] } : {}),
    },
    orderBy: { createdAt: 'desc' },
    take: 100,
  });
  return (
    <AdminShell staff={staff} portal="admin" title="Orders">
      <Panel title={`Orders (${orders.length})`} action={<a className="button button-outline sm" href="/api/admin/orders/export">Export CSV</a>}>
        <div className="chips">
          <Link href="/admin/orders" className={!status ? 'on' : ''}>All</Link>
          {Object.entries(STATUS_LABEL).map(([k, v]) => <Link key={k} href={`/admin/orders?status=${k}`} className={status === k ? 'on' : ''}>{v}</Link>)}
        </div>
        <form className="toolbar" action="/admin/orders">
          {status && <input type="hidden" name="status" value={status} />}
          <input className="field" name="q" defaultValue={q} placeholder="Order number / phone / name" /><button className="button button-outline sm">Search</button>
        </form>
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Order</th><th>Customer</th><th>Payment</th><th>Total</th><th>Status</th></tr></thead>
          <tbody>{orders.map((o) => (
            <tr key={o.id}>
              <td><Link href={`/admin/orders/${o.id}`}><b>{o.number}</b></Link><small>{fmtDate(o.createdAt)}</small></td>
              <td>{o.name}<small>{o.phone} · {o.district}</small></td>
              <td>{METHOD_LABEL[o.paymentMethod]}<small><Pill code={o.paymentStatus} label={PAY_STATUS_LABEL[o.paymentStatus]} /></small></td>
              <td>{taka(o.total)}</td>
              <td><Pill code={o.status} label={STATUS_LABEL[o.status]} /></td>
            </tr>
          ))}{orders.length === 0 && <tr><td colSpan={5} className="muted">No orders found</td></tr>}</tbody>
        </table></div>
      </Panel>
    </AdminShell>
  );
}
