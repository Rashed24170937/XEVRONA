import { notFound } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { requireProductManager } from '@/lib/auth';
import { AdminShell } from '@/components/admin/shell';
import { ProductForm } from '@/components/admin/product-form';

export default async function EditProduct({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Record<string, string | undefined>> }) {
  const staff = await requireProductManager();
  const { id } = await params;
  const [p, categories, sp] = await Promise.all([prisma.product.findUnique({ where: { id } }), prisma.category.findMany({ orderBy: { name: 'asc' } }), searchParams]);
  if (!p) notFound();
  return <AdminShell staff={staff} portal="admin" title="Edit Product"><ProductForm p={p} categories={categories} error={sp.error} /></AdminShell>;
}
