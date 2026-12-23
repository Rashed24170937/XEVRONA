import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { getStats } from '@/lib/stats';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill, StatCard } from '@/components/admin/ui';
import { AreaChart, BarList } from '@/components/admin/charts';
import { STATUS_LABEL, fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'Super Admin Dashboard', robots: { index: false } };

export default async function SuperHome() {
  const staff = await requireStaff('super');
  const st = await getStats();
  const [orders, paid, activeTeam, recentLogs] = await Promise.all([
    prisma.order.aggregate({ where: { status: { notIn: ['CANCELLED', 'RETURNED'] } }, _sum: { total: true }, _count: true }),
    prisma.order.aggregate({ where: { paymentStatus: 'PAID' }, _sum: { total: true } }),
    prisma.staff.count({ where: { active: true } }),
    prisma.auditLog.findMany({ orderBy: { createdAt: 'desc' }, take: 6 }),
  ]);

  return (
    <AdminShell staff={staff} portal="super" title="Super Admin Dashboard">
      <div className="stats">
        <StatCard tone="ink" label="Total Sales" value={taka(orders._sum.total || 0)} sub={orders._count + " non-cancelled orders"} />
        <StatCard tone="sand" label="Paid Collection" value={taka(paid._sum.total || 0)} sub="Successfully marked paid" />
        <StatCard tone="clay" label="Pending Orders" value={String(st.pending)} sub="Awaiting confirmation" />
        <StatCard tone="taupe" label="Active Team" value={String(activeTeam)} sub="Admins and Super Admins" />
      </div>
      <div className="grid-2">
        <Panel title="Sales (last 30 days)"><AreaChart data={st.series} /></Panel>
        <Panel title="Best Sellers"><BarList rows={st.top.map((t) => ({ label: t.name, value: t.qty, note: t.qty + " units" }))} /></Panel>
      </div>
      <div className="grid-2">
        <Panel title="Recent Orders" action={<Link href="/admin/orders" className="text-link">View all</Link>}>
          <div className="table-wrap"><table className="tbl">
            <thead><tr><th>Order</th><th>Customer</th><th>Total</th><th>Status</th></tr></thead>
            <tbody>{st.recent.map((o) => (
              <tr key={o.id}><td><Link href={"/admin/orders/" + o.id}><b>{o.number}</b></Link><small>{fmtDate(o.createdAt)}</small></td><td>{o.name}<small>{o.phone}</small></td><td>{taka(o.total)}</td><td><Pill code={o.status} label={STATUS_LABEL[o.status]} /></td></tr>
            ))}{st.recent.length === 0 && <tr><td colSpan={4} className="muted">No orders yet</td></tr>}</tbody>
          </table></div>
        </Panel>
        <Panel title="Recent Owner Activity" action={<Link href="/super/logs" className="text-link">All logs</Link>}>
          <ul className="log">{recentLogs.map((l) => <li key={l.id}><b>{l.action}</b> {l.detail && <span>— {l.detail}</span>}<small>{l.actor} · {fmtDate(l.createdAt)}</small></li>)}{recentLogs.length === 0 && <li className="muted">No activity recorded</li>}</ul>
        </Panel>
      </div>
      <div className="grid-2">
        <Panel title="Owner Controls">
          <div className="stack">
            <Link href="/super/team" className="text-link">Admin Team & Permissions →</Link>
            <Link href="/super/settings" className="text-link">Website Settings →</Link>
            <Link href="/super/logs" className="text-link">Activity & Audit Logs →</Link>
            <Link href="/admin/profit" className="text-link">Profit & Finance →</Link>
          </div>
        </Panel>
        <Panel title="Store Operations">
          <div className="stack">
            <Link href="/admin/orders" className="text-link">Manage Orders →</Link>
            <Link href="/admin/products" className="text-link">Manage Products →</Link>
            <Link href="/admin/customers" className="text-link">Customer Directory →</Link>
          </div>
        </Panel>
      </div>
    </AdminShell>
  );
}
