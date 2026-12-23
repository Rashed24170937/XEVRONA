import Link from 'next/link';
import { getStaff } from '@/lib/auth';
import { getStats } from '@/lib/stats';
import { LoginForm } from '@/components/admin/login-form';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill, StatCard } from '@/components/admin/ui';
import { AreaChart, BarList } from '@/components/admin/charts';
import { STATUS_LABEL, fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'XEVRONA Admin Panel', robots: { index: false } };

export default async function AdminHome() {
  const staff = await getStaff();

  // The canonical /admin URL is also the Admin sign-in entry point.
  if (!staff) {
    return (
      <div className="auth">
        <div className="auth-art"><div className="wordmark">XEVRONA</div><p>Admin Panel</p></div>
        <div className="auth-form">
          <h1>Admin Panel Login</h1>
          <p className="muted">Enter your authorised Admin Member email and password to continue.</p>
          <LoginForm portal="admin" />
        </div>
      </div>
    );
  }

  const st = await getStats();
  return (
    <AdminShell staff={staff} portal="admin" title="XEVRONA Control Center">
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
    </AdminShell>
  );
}
