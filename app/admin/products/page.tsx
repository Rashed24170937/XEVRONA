import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { requireProductPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel, Pill } from '@/components/admin/ui';
import { deleteProduct } from '@/app/actions/admin';
import { taka } from '@/lib/format';

export const metadata = { title: 'Products', robots: { index: false } };

export default async function Products({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const staff = await requireProductPermission('canReadProducts');
  const q = (await searchParams).q?.trim();
  const products = await prisma.product.findMany({ where: q ? { name: { contains: q, mode: 'insensitive' } } : {}, include: { category: true }, orderBy: { createdAt: 'desc' } });
  const canCreate = staff.role === 'SUPER_ADMIN' || staff.canCreateProducts;
  const canRemove = staff.role === 'SUPER_ADMIN' || staff.canDeleteProducts || staff.canArchiveProducts;
  return (
    <AdminShell staff={staff} portal="admin" title="Products">
      <Panel title={`All Products (${products.length})`} action={canCreate ? <Link className="button button-dark sm" href="/admin/products/new">+ New Product</Link> : undefined}>
        <form className="toolbar" action="/admin/products"><input className="field" name="q" defaultValue={q} placeholder="Search by name" /><button className="button button-outline sm">Search</button></form>
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Product</th><th>Category</th><th>Price</th><th>Stock</th><th>Status</th><th></th></tr></thead>
          <tbody>{products.map((p) => (
            <tr key={p.id}>
              <td className="prod-cell">{p.images[0] ? <img src={p.images[0]} alt="" /> : <i />}<Link href={`/admin/products/${p.id}`}><b>{p.name}</b></Link></td>
              <td>{p.category?.name || '—'}</td>
              <td>{taka(p.price)}</td>
              <td className={p.stock <= 5 ? 'low' : ''}>{p.stock}</td>
              <td>{p.active ? <Pill code="PAID" label="Active" /> : <Pill code="REFUNDED" label="Hidden" />}</td>
              <td className="act"><Link href={`/admin/products/${p.id}`} className="text-link">View</Link>
                {canRemove && <form action={deleteProduct}><input type="hidden" name="id" value={p.id} /><button className="link-btn danger">Archive / Delete</button></form>}</td>
            </tr>
          ))}{products.length === 0 && <tr><td colSpan={6} className="muted">No products</td></tr>}</tbody>
        </table></div>
      </Panel>
    </AdminShell>
  );
}
