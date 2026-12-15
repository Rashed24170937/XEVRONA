import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { CategoryManager } from '@/components/admin/category-manager';

export const metadata = { title: 'Categories', robots: { index: false } };

export default async function SuperCategories() {
  const staff = await requireStaff('super');
  const categories = await prisma.category.findMany({ include: { _count: { select: { products: true } } }, orderBy: { name: 'asc' } });
  return <AdminShell staff={staff} portal="super" title="Categories"><CategoryManager categories={categories} permissions={{ canCreate: true, canEdit: true, canDelete: true, canUploadImages: true }} /></AdminShell>;
}
