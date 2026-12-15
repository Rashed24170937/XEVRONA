import { prisma } from '@/lib/prisma';
import { requireProductPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { CategoryManager } from '@/components/admin/category-manager';

export const metadata = { title: 'Categories', robots: { index: false } };

export default async function Categories() {
  const staff = await requireProductPermission('canReadProducts');
  const cats = await prisma.category.findMany({ include: { _count: { select: { products: true } } }, orderBy: { name: 'asc' } });
  const isSuper = staff.role === 'SUPER_ADMIN';
  return <AdminShell staff={staff} portal="admin" title="Categories"><CategoryManager categories={cats} permissions={{
    canCreate: isSuper || staff.canCreateProducts,
    canEdit: isSuper || staff.canEditProducts,
    canDelete: isSuper || staff.canDeleteProducts,
    canUploadImages: isSuper || staff.canCreateProducts || staff.canEditProducts,
  }} /></AdminShell>;
}
