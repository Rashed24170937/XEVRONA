import { redirect } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel, StatCard } from '@/components/admin/ui';
import { taka } from '@/lib/format';

export const metadata = { title: 'Profit & Finance', robots: { index: false } };

export default async function ProfitPage() {
  const staff = await requireStaff('admin');
  if (staff.role !== 'SUPER_ADMIN') redirect('/admin');

  const items = await prisma.orderItem.findMany({
    where: { order: { status: 'DELIVERED', paymentStatus: 'PAID' } },
    select: { name: true, price: true, unitCost: true, costRecorded: true, qty: true },
    orderBy: { order: { createdAt: 'desc' } },
  });
  const revenue = items.reduce((sum, item) => sum + item.price * item.qty, 0);
  const costItems = items.filter((item) => item.costRecorded);
  const cost = costItems.reduce((sum, item) => sum + item.unitCost * item.qty, 0);
  const profit = costItems.reduce((sum, item) => sum + (item.price - item.unitCost) * item.qty, 0);
  const missing = items.filter((item) => !item.costRecorded).reduce((sum, item) => sum + item.qty, 0);
  const grouped = new Map<string, { qty: number; revenue: number; cost: number; profit: number }>();
  for (const item of costItems) {
    const row = grouped.get(item.name) || { qty: 0, revenue: 0, cost: 0, profit: 0 };
    row.qty += item.qty;
    row.revenue += item.price * item.qty;
    row.cost += item.unitCost * item.qty;
    row.profit += (item.price - item.unitCost) * item.qty;
    grouped.set(item.name, row);
  }
  const rows = [...grouped.entries()].sort((a, b) => b[1].profit - a[1].profit);

  return <AdminShell staff={staff} portal="admin" title="Profit & Finance">
    <div className="stats">
      <StatCard tone="ink" label="Delivered & Paid Revenue" value={taka(revenue)} sub="Excludes cancelled, returned and unpaid orders" />
      <StatCard tone="sand" label="Recorded Product Cost" value={taka(cost)} sub="Based on saved order-time cost" />
      <StatCard tone="clay" label="Gross Product Profit" value={taka(profit)} sub="Revenue minus product cost" />
      <StatCard tone="taupe" label="Items Missing Cost" value={String(missing)} sub="Older orders without cost snapshots" />
    </div>
    <Panel title="Product Profit Breakdown">
      <div className="table-wrap"><table className="tbl">
        <thead><tr><th>Product</th><th>Units</th><th>Sales</th><th>Cost</th><th>Gross Profit</th></tr></thead>
        <tbody>{rows.map(([name, row]) => <tr key={name}><td><b>{name}</b></td><td>{row.qty}</td><td>{taka(row.revenue)}</td><td>{taka(row.cost)}</td><td><b>{taka(row.profit)}</b></td></tr>)}
        {rows.length === 0 && <tr><td colSpan={5} className="muted">No delivered and paid orders with recorded product cost yet.</td></tr>}</tbody>
      </table></div>
      {missing > 0 && <p className="muted">Historical orders placed before cost tracking was enabled are excluded from gross profit. Their original purchase cost cannot be reconstructed reliably.</p>}
      <p className="muted">Gross product profit does not yet deduct delivery, payment gateway, marketing, tax or operating expenses.</p>
    </Panel>
  </AdminShell>;
}
