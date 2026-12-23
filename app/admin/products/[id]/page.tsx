import { notFound } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { requireProductPermission } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { ProductForm } from '@/components/admin/product-form';

export default async function EditProduct({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Record<string, string | undefined>> }) {
  const staff = await requireProductPermission('canReadProducts');
  const { id } = await params;
  const [p, categories, sp] = await Promise.all([prisma.product.findUnique({ where: { id }, include: { variants: { orderBy: [{ color: 'asc' }, { size: 'asc' }] } } }), prisma.category.findMany({ orderBy: { name: 'asc' } }), searchParams]);
  if (!p) notFound();
  const isSuper = staff.role === 'SUPER_ADMIN';
  return <AdminShell staff={staff} portal="admin" title="Product Details"><ProductForm p={p} categories={categories} error={sp.error} permissions={{
    canEdit: isSuper || staff.canEditProducts,
    canManageInventory: isSuper || staff.canManageInventory,
    canPublish: isSuper || staff.canPublishProducts,
    canArchive: isSuper || staff.canArchiveProducts,
    canUploadImages: isSuper || staff.canEditProducts || staff.canCreateProducts,
    canManageCost: isSuper,
  }} /></AdminShell>;
}
