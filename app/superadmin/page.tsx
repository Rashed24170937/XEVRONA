import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { getStaff } from '@/lib/auth';
import { getStats } from '@/lib/stats';
import { LoginForm } from '@/components/admin/login-form';
import { AdminShell } from '@/components/admin/shell';
import { Panel, StatCard } from '@/components/admin/ui';
import { AreaChart, BarList } from '@/components/admin/charts';
import { taka } from '@/lib/format';

export const metadata = { title: 'XEVRONA Super Admin Panel', robots: { index: false } };

export default async function SuperHome() {
  const staff = await getStaff();

  // The canonical /superadmin URL is also the Super Admin sign-in entry point.
  if (!staff) {
    return (
      <div className="auth">
        <div className="auth-art"><div className="wordmark">XEVRONA</div><p>Super Admin Panel</p></div>
        <div className="auth-form">
          <h1>Super Admin Panel Login</h1>
          <p className="muted">Sign in with your authorised Super Admin email and password.</p>
          <LoginForm portal="super" />
        </div>
      </div>
    );
  }

  const st = await getStats();
  const [orders, paid, activeTeam] = await Promise.all([
    prisma.order.aggregate({ where: { status: { notIn: ['CANCELLED', 'RETURNED'] } }, _sum: { total: true }, _count: true }),
    prisma.order.aggregate({ where: { paymentStatus: 'PAID' }, _sum: { total: true } }),
    prisma.staff.count({ where: { active: true } }),
  ]);

  return (
    <AdminShell staff={staff} portal="super" title="Super Admin Panel Dashboard">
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
        <Panel title="Admin Panel Governance">
          <div className="stack">
            <Link href="/super/team" className="text-link">Create, disable or remove Admin accounts →</Link>
            <Link href="/super/team" className="text-link">Assign and change Admin permissions →</Link>
            <Link href="/super/logs" className="text-link">Review Admin activity and audit logs →</Link>
          </div>
        </Panel>
        <Panel title="Owner Controls">
          <div className="stack">
            <Link href="/superadmin/profit" className="text-link">Profit & Finance and product cost reports →</Link>
            <Link href="/super/settings" className="text-link">Website, delivery and payment settings →</Link>
            <Link href="/super/settings" className="text-link">Super Admin login and password security →</Link>
            <Link href="/super/logs" className="text-link">Security and activity history →</Link>
          </div>
        </Panel>
      </div>
    </AdminShell>
  );
}
