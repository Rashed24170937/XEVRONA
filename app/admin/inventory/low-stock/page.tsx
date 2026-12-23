import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { requireProductPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';

export const metadata = { title: 'Low-stock Alerts', robots: { index: false } };

export default async function LowStockAlerts() {
  const staff = await requireProductPermission('canManageInventory');
  const products = await prisma.product.findMany({
    where: { active: true },
    include: { variants: { orderBy: [{ color: 'asc' }, { size: 'asc' }] } },
    orderBy: { stock: 'asc' },
  });
  const low = products.filter((p) => p.stock <= p.lowStockThreshold);
  const variantAlerts = products.flatMap((p) => p.variants.filter((v) => v.stock <= p.lowStockThreshold).map((v) => ({
    id: v.id, productId: p.id, name: p.name, option: [v.color, v.size].filter(Boolean).join(' / '),
    stock: v.stock, threshold: p.lowStockThreshold,
  })));
  return (
    <AdminShell staff={staff} portal="admin" title="Low-stock Alerts">
      <div className="stats">
        <div className="stat"><span>Products at / below threshold</span><b>{low.length}</b></div>
        <div className="stat"><span>Variants at / below threshold</span><b>{variantAlerts.length}</b></div>
      </div>
      <Panel title="Products needing restock" action={<Link className="text-link" href="/admin/inventory/history">Inventory history</Link>}>
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Product</th><th>Available stock</th><th>Alert threshold</th><th>Action</th></tr></thead>
          <tbody>{low.map((p) => (
            <tr key={p.id}><td><b>{p.name}</b></td><td className="low">{p.stock}</td><td>{p.lowStockThreshold}</td><td><Link className="text-link" href={`/admin/products/${p.id}`}>Update stock</Link></td></tr>
          ))}{low.length === 0 && <tr><td colSpan={4} className="muted">No products currently need restocking.</td></tr>}</tbody>
        </table></div>
      </Panel>
      <Panel title="Variants needing restock">
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Product</th><th>Option</th><th>Stock</th><th>Threshold</th></tr></thead>
          <tbody>{variantAlerts.map((v) => (
            <tr key={v.id}><td><Link className="text-link" href={`/admin/products/${v.productId}`}>{v.name}</Link></td><td>{v.option}</td><td className="low">{v.stock}</td><td>{v.threshold}</td></tr>
          ))}{variantAlerts.length === 0 && <tr><td colSpan={4} className="muted">No variants currently need restocking.</td></tr>}</tbody>
        </table></div>
      </Panel>
    </AdminShell>
  );
}
