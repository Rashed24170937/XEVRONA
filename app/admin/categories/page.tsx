import { prisma } from '@/lib/prisma';
import { requireProductManager } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { deleteCategory, saveCategory } from '@/app/actions/admin';

export const metadata = { title: 'Categories', robots: { index: false } };

export default async function Categories() {
  const staff = await requireProductManager();
  const cats = await prisma.category.findMany({ include: { _count: { select: { products: true } } }, orderBy: { name: 'asc' } });
  return (
    <AdminShell staff={staff} portal="admin" title="Categories">
      <div className="grid-2">
        <Panel title="New Category">
          <form action={saveCategory} className="stack">
            <input className="field" name="name" placeholder="Category name *" required />
            <input className="field" name="image" placeholder="Image link (shown on homepage, optional)" />
            <button className="button button-dark">Add</button>
          </form>
        </Panel>
        <Panel title={`All Categories (${cats.length})`}>
          <table className="tbl"><tbody>{cats.map((c) => (
            <tr key={c.id}><td><b>{c.name}</b></td><td>{c._count.products} products</td><td className="act"><form action={deleteCategory}><input type="hidden" name="id" value={c.id} /><button className="link-btn danger">Delete</button></form></td></tr>
          ))}{cats.length === 0 && <tr><td className="muted">No categories</td></tr>}</tbody></table>
        </Panel>
      </div>
    </AdminShell>
  );
}
