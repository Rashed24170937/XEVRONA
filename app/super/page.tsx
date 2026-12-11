import Link from 'next/link';
import { PasswordSettings } from '@/components/admin/password-settings';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { getStats } from '@/lib/stats';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill, StatCard } from '@/components/admin/ui';
import { AreaChart, BarList } from '@/components/admin/charts';
import { METHOD_LABEL, STATUS_LABEL, fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'Super Admin', robots: { index: false } };

export default async function SuperHome() {
  const staff = await requireStaff('super');
  const [st, total, byMethod, staffCount, customers, logs, collected] = await Promise.all([
    getStats(),
    prisma.order.aggregate({ where: { status: { notIn: ['CANCELLED', 'RETURNED'] } }, _sum: { total: true }, _count: true }),
    prisma.order.groupBy({ by: ['paymentMethod'], where: { status: { notIn: ['CANCELLED', 'RETURNED'] } }, _count: { _all: true }, _sum: { total: true } }),
    prisma.staff.count({ where: { active: true } }),
    prisma.order.groupBy({ by: ['phone'] }).then((r) => r.length),
    prisma.auditLog.findMany({ orderBy: { createdAt: 'desc' }, take: 8 }),
    prisma.order.aggregate({ where: { paymentStatus: 'PAID' }, _sum: { total: true } }),
  ]);
  return (
    <AdminShell staff={staff} portal="super" title="Super Dashboard">
      <Panel title="Login Security"><PasswordSettings hasPassword={Boolean(staff.passwordHash)} /></Panel>
      <div className="stats">
        <StatCard tone="ink" label="Total Sales" value={taka(total._sum.total || 0)} sub={`${total._count} orders`} />
        <StatCard tone="sand" label="Paid (Collected)" value={taka(collected._sum.total || 0)} sub="PAID orders" />
        <StatCard tone="clay" label="Total Customers" value={String(customers)} sub="Unique mobile numbers" />
        <StatCard tone="taupe" label="Active Team Members" value={String(staffCount)} sub="Admin + Super Admin" />
      </div>
      <div className="grid-2">
        <Panel title="Sales (last 30 days)"><AreaChart data={st.series} /></Panel>
        <Panel title="By payment method"><BarList rows={byMethod.map((m) => ({ label: METHOD_LABEL[m.paymentMethod], value: m._count._all, note: `${m._count._all} orders · ${taka(m._sum.total || 0)}` }))} /></Panel>
      </div>
      <div className="grid-2">
        <Panel title="Recent Orders" action={<Link href="/admin/orders" className="text-link">View all</Link>}>
          <div className="table-wrap"><table className="tbl"><tbody>{st.recent.map((o) => (
            <tr key={o.id}><td><Link href={`/admin/orders/${o.id}`}><b>{o.number}</b></Link><small>{o.name}</small></td><td>{taka(o.total)}</td><td><Pill code={o.status} label={STATUS_LABEL[o.status]} /></td></tr>
          ))}</tbody></table></div>
        </Panel>
        <Panel title="Recent Activity" action={<Link href="/super/logs" className="text-link">All logs</Link>}>
          <ul className="log">{logs.map((l) => <li key={l.id}><b>{l.action}</b> {l.detail && <span>— {l.detail}</span>}<small>{l.actor} · {fmtDate(l.createdAt)}</small></li>)}{logs.length === 0 && <li className="muted">No logs</li>}</ul>
        </Panel>
      </div>
    </AdminShell>
  );
}
