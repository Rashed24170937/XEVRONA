import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { getStats } from '@/lib/stats';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill, StatCard } from '@/components/admin/ui';
import { AreaChart, BarList } from '@/components/admin/charts';
import { STATUS_LABEL, fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'XEVRONA Control Center', robots: { index: false } };

export default async function AdminHome() {
  const staff = await requireStaff('admin');
  const st = await getStats();
  const ownerData = staff.role === 'SUPER_ADMIN'
    ? await Promise.all([
        prisma.order.aggregate({ where: { status: { notIn: ['CANCELLED', 'RETURNED'] } }, _sum: { total: true }, _count: true }),
        prisma.order.aggregate({ where: { paymentStatus: 'PAID' }, _sum: { total: true } }),
        prisma.staff.count({ where: { active: true } }),
        prisma.auditLog.findMany({ orderBy: { createdAt: 'desc' }, take: 6 }),
      ])
    : null;

  return (
    <AdminShell staff={staff} portal="admin" title="XEVRONA Control Center">
      {ownerData ? (
        <>
          <div className="stats">
            <StatCard tone="ink" label="Total Sales" value={taka(ownerData[0]._sum.total || 0)} sub={`${ownerData[0]._count} non-cancelled orders`} />
            <StatCard tone="sand" label="Paid Collection" value={taka(ownerData[1]._sum.total || 0)} sub="Successfully marked paid" />
            <StatCard tone="clay" label="Pending Orders" value={String(st.pending)} sub="Awaiting confirmation" />
            <StatCard tone="taupe" label="Active Team" value={String(ownerData[2])} sub="Admins and Super Admins" />
          </div>
          <div className="grid-2">
            <Panel title="Sales (last 30 days)"><AreaChart data={st.series} /></Panel>
            <Panel title="Best Sellers"><BarList rows={st.top.map((t) => ({ label: t.name, value: t.qty, note: `${t.qty} units` }))} /></Panel>
          </div>
          <div className="grid-2">
            {staff.canReadOrders && <Panel title="Recent Orders" action={<Link href="/admin/orders" className="text-link">View all</Link>}>
              <div className="table-wrap"><table className="tbl">
                <thead><tr><th>Order</th><th>Customer</th><th>Total</th><th>Status</th></tr></thead>
                <tbody>{st.recent.map((o) => (
                  <tr key={o.id}><td><Link href={`/admin/orders/${o.id}`}><b>{o.number}</b></Link><small>{fmtDate(o.createdAt)}</small></td><td>{o.name}<small>{o.phone}</small></td><td>{taka(o.total)}</td><td><Pill code={o.status} label={STATUS_LABEL[o.status]} /></td></tr>
                ))}{st.recent.length === 0 && <tr><td colSpan={4} className="muted">No orders yet</td></tr>}</tbody>
              </table></div>
            </Panel>}
            <Panel title="Recent Owner Activity" action={<Link href="/super/logs" className="text-link">All logs</Link>}>
              <ul className="log">{ownerData[3].map((l) => <li key={l.id}><b>{l.action}</b> {l.detail && <span>— {l.detail}</span>}<small>{l.actor} · {fmtDate(l.createdAt)}</small></li>)}{ownerData[3].length === 0 && <li className="muted">No activity recorded</li>}</ul>
            </Panel>
          </div>
        </>
      ) : (
        <>
          <div className="stats">
            <StatCard tone="ink" label="Today's Sales" value={taka(st.todaySales)} sub={`${st.todayCount} orders`} />
            <StatCard tone="sand" label="Last 30 Days' Sales" value={taka(st.monthSales)} sub={`${st.monthCount} orders`} />
            <StatCard tone="clay" label="New (Pending) Orders" value={String(st.pending)} sub="Awaiting confirmation" />
            <StatCard tone="taupe" label="Active Products" value={String(st.activeProducts)} sub={`${st.lowStock.length} low on stock`} />
          </div>
          <div className="grid-2">
            <Panel title="Sales (last 30 days)"><AreaChart data={st.series} /></Panel>
            <Panel title="Best Sellers"><BarList rows={st.top.map((t) => ({ label: t.name, value: t.qty, note: `${t.qty} units` }))} /></Panel>
          </div>
          <div className="grid-2">
            {staff.canReadOrders && <Panel title="Recent Orders" action={<Link href="/admin/orders" className="text-link">View all</Link>}>
              <div className="table-wrap"><table className="tbl">
                <thead><tr><th>Order</th><th>Customer</th><th>Total</th><th>Status</th></tr></thead>
                <tbody>{st.recent.map((o) => (
                  <tr key={o.id}><td><Link href={`/admin/orders/${o.id}`}><b>{o.number}</b></Link><small>{fmtDate(o.createdAt)}</small></td><td>{o.name}<small>{o.phone}</small></td><td>{taka(o.total)}</td><td><Pill code={o.status} label={STATUS_LABEL[o.status]} /></td></tr>
                ))}{st.recent.length === 0 && <tr><td colSpan={4} className="muted">No orders yet</td></tr>}</tbody>
              </table></div>
            </Panel>}
            {staff.canManageInventory && <Panel title="Low Stock" action={<Link href="/admin/products" className="text-link">Products</Link>}>
              <BarList color="#a17b62" rows={st.lowStock.map((p) => ({ label: p.name, value: p.stock, note: `${p.stock} units` }))} />
            </Panel>}
          </div>
        </>
      )}
    </AdminShell>
  );
}
