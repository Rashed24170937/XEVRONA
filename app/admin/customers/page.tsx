import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'Customers', robots: { index: false } };

export default async function Customers() {
  const staff = await requireStaff('admin');
  const groups = await prisma.order.groupBy({
    by: ['phone'],
    where: { status: { notIn: ['CANCELLED', 'RETURNED'] } },
    _count: { _all: true },
    _sum: { total: true },
    _max: { createdAt: true },
    orderBy: { _sum: { total: 'desc' } },
    take: 200,
  });
  const latest = await prisma.order.findMany({ where: { phone: { in: groups.map((g) => g.phone) } }, orderBy: { createdAt: 'desc' }, select: { phone: true, name: true, district: true } });
  const info = new Map<string, { name: string; district: string }>();
  for (const o of latest) if (!info.has(o.phone)) info.set(o.phone, o);
  return (
    <AdminShell staff={staff} portal="admin" title="Customers">
      <Panel title={`Customers (${groups.length})`}>
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Name</th><th>Mobile</th><th>District</th><th>Orders</th><th>Total purchased</th><th>Latest</th></tr></thead>
          <tbody>{groups.map((g) => (
            <tr key={g.phone}><td><b>{info.get(g.phone)?.name}</b></td><td>{g.phone}</td><td>{info.get(g.phone)?.district}</td><td>{g._count._all}</td><td>{taka(g._sum.total || 0)}</td><td>{g._max.createdAt ? fmtDate(g._max.createdAt) : ''}</td></tr>
          ))}{groups.length === 0 && <tr><td colSpan={6} className="muted">No customers yet</td></tr>}</tbody>
        </table></div>
      </Panel>
    </AdminShell>
  );
}
