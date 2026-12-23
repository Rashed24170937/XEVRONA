import { prisma } from '@/lib/prisma';
import { requireProductPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { ProductForm } from '@/components/admin/product-form';

export default async function NewProduct({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const staff = await requireProductPermission('canCreateProducts');
  const [categories, sp] = await Promise.all([prisma.category.findMany({ orderBy: { name: 'asc' } }), searchParams]);
  const isSuper = staff.role === 'SUPER_ADMIN';
  return <AdminShell staff={staff} portal="admin" title="New Product"><ProductForm categories={categories} error={sp.error} permissions={{
    canEdit: true,
    canManageInventory: isSuper || staff.canManageInventory,
    canPublish: isSuper || staff.canPublishProducts,
    canArchive: isSuper || staff.canArchiveProducts,
    canUploadImages: true,
    canManageCost: isSuper,
  }} /></AdminShell>;
}
