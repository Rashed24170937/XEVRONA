import { prisma } from '@/lib/prisma';
import { requireStaff } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { ProductForm } from '@/components/admin/product-form';

export default async function NewProduct({ searchParams }: { searchParams: Promise<Record<string, string | undefined>> }) {
  const staff = await requireStaff('admin');
  const [categories, sp] = await Promise.all([prisma.category.findMany({ orderBy: { name: 'asc' } }), searchParams]);
  return <AdminShell staff={staff} portal="admin" title="New Product"><ProductForm categories={categories} error={sp.error} /></AdminShell>;
}
