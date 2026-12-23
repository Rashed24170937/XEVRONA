import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { requireAdminPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { fmtDate, taka } from '@/lib/format';

export const metadata = { title: 'Customers', robots: { index: false } };

export default async function Customers({ searchParams }: { searchParams: Promise<{ q?: string }> }) {
  const staff = await requireAdminPermission('canReadCustomers');
  const { q: rawQuery } = await searchParams;
  const q = rawQuery?.trim();
  const groups = await prisma.order.groupBy({
    by: ['phone'],
    where: {
      status: { notIn: ['CANCELLED', 'RETURNED'] },
      ...(q ? { OR: [{ phone: { contains: q } }, { name: { contains: q, mode: 'insensitive' } }] } : {}),
    },
    _count: { _all: true },
    _sum: { total: true },
    _max: { createdAt: true },
    orderBy: { _sum: { total: 'desc' } },
    take: 200,
  });
  const phones = groups.map((group) => group.phone);
  const [latest, registered] = await Promise.all([
    prisma.order.findMany({
      where: { phone: { in: phones } },
      orderBy: { createdAt: 'desc' },
      select: { phone: true, name: true, district: true },
    }),
    prisma.customer.findMany({ where: { phone: { in: phones } }, select: { phone: true, email: true } }),
  ]);
  const info = new Map<string, { name: string; district: string }>();
  for (const order of latest) if (!info.has(order.phone)) info.set(order.phone, order);
  const accounts = new Map(registered.filter((customer) => customer.phone).map((customer) => [customer.phone as string, customer]));

  return (
    <AdminShell staff={staff} portal="admin" title="Customers">
      <Panel title={`Customers (${groups.length})`}>
        <form className="toolbar" action="/admin/customers">
          <input className="field" name="q" defaultValue={q} placeholder="Search customer name or mobile" />
          <button className="button button-outline sm">Search</button>
          {q && <Link href="/admin/customers" className="button button-outline sm">Clear</Link>}
        </form>
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Name</th><th>Mobile</th><th>Account</th><th>District</th><th>Orders</th><th>Total order value</th><th>Latest</th><th>Details</th></tr></thead>
          <tbody>{groups.map((group) => {
            const customer = info.get(group.phone);
            const account = accounts.get(group.phone);
            return (
              <tr key={group.phone}>
                <td><b>{customer?.name || 'Customer'}</b>{account?.email && <small>{account.email}</small>}</td>
                <td>{group.phone}</td>
                <td>{account ? 'Registered' : 'Guest'}</td>
                <td>{customer?.district || '—'}</td>
                <td>{group._count._all}</td>
                <td>{taka(group._sum.total || 0)}</td>
                <td>{group._max.createdAt ? fmtDate(group._max.createdAt) : ''}</td>
                <td><Link href={`/admin/customers/${encodeURIComponent(group.phone)}`} className="text-link">View profile →</Link></td>
              </tr>
            );
          })}{groups.length === 0 && <tr><td colSpan={8} className="muted">No customers found</td></tr>}</tbody>
        </table></div>
      </Panel>
    </AdminShell>
  );
}
