import { prisma } from '@/lib/prisma';
import { requireProductManager } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { CategoryManager } from '@/components/admin/category-manager';

export const metadata = { title: 'Categories', robots: { index: false } };

export default async function Categories() {
  const staff = await requireProductManager();
  const cats = await prisma.category.findMany({ include: { _count: { select: { products: true } } }, orderBy: { name: 'asc' } });
  return <AdminShell staff={staff} portal="admin" title="Categories"><CategoryManager categories={cats} /></AdminShell>;
}
