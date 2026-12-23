import Link from 'next/link';
import { prisma } from '@/lib/prisma';
import { requireProductPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';

export const metadata = { title: 'Inventory History', robots: { index: false } };

export default async function InventoryHistory() {
  const staff = await requireProductPermission('canManageInventory');
  const movements = await prisma.inventoryMovement.findMany({ orderBy: { createdAt: 'desc' }, take: 150 });
  return (
    <AdminShell staff={staff} portal="admin" title="Inventory History">
      <Panel title={`Recent stock movements (${movements.length})`} action={<Link className="text-link" href="/admin/inventory/low-stock">Low-stock alerts</Link>}>
        <div className="table-wrap"><table className="tbl">
          <thead><tr><th>Date</th><th>Product</th><th>Movement</th><th>Change</th><th>Before → After</th><th>Reason / Reference</th><th>By</th></tr></thead>
          <tbody>{movements.map((m) => (
            <tr key={m.id}>
              <td>{m.createdAt.toLocaleString('en-GB', { timeZone: 'Asia/Dhaka' })}</td>
              <td><b>{m.productName}</b>{m.variantLabel && <small>{m.variantLabel}</small>}</td>
              <td>{m.movementType.replaceAll('_', ' ')}</td>
              <td className={m.quantityDelta < 0 ? 'low' : ''}>{m.quantityDelta > 0 ? '+' : ''}{m.quantityDelta}</td>
              <td>{m.stockBefore} → {m.stockAfter}</td>
              <td>{m.reason}{m.reference && <small>{m.reference}</small>}</td>
              <td>{m.actor || 'System'}</td>
            </tr>
          ))}{movements.length === 0 && <tr><td colSpan={7} className="muted">No inventory movements recorded yet.</td></tr>}</tbody>
        </table></div>
      </Panel>
    </AdminShell>
  );
}
