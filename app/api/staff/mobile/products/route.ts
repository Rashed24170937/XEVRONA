import { NextResponse } from 'next/server';
import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { getStaff, type ProductPermission } from '@/lib/auth';
import { audit } from '@/lib/audit';
import { shortId, slugify } from '@/lib/format';
import { hasMobileStaffPermission } from '@/lib/mobile-staff-permissions';

export const dynamic = 'force-dynamic';

const imageSchema = z.string().trim().max(2048).refine(
  (value) => value.startsWith('/') || /^https?:\/\//i.test(value),
);
const variantSchema = z.object({
  color: z.string().trim().min(1).max(40),
  size: z.string().trim().max(40).nullable().optional(),
  price: z.number().int().min(1).max(1_000_000_000),
  stock: z.number().int().min(0).max(1_000_000_000),
  image: imageSchema.nullable().optional(),
});
const productSchema = z.object({
  name: z.string().trim().min(2).max(200),
  description: z.string().max(10000).nullable().optional(),
  price: z.number().int().min(1).max(1_000_000_000),
  comparePrice: z.number().int().min(0).nullable().optional(),
  stock: z.number().int().min(0).max(1_000_000_000).optional(),
  availabilityLabel: z.string().trim().max(40).optional(),
  badge: z.string().trim().max(40).nullable().optional(),
  featured: z.boolean().optional(),
  active: z.boolean().optional(),
  categoryId: z.string().trim().min(1).nullable().optional(),
  images: z.array(imageSchema).max(8).optional(),
  variants: z.array(variantSchema).max(100).optional(),
});

function allowed(staff: NonNullable<Awaited<ReturnType<typeof getStaff>>>, permission: ProductPermission) {
  return hasMobileStaffPermission(staff, permission);
}

function denied() {
  return NextResponse.json({ error: 'You do not have permission to perform this action.' }, { status: 403 });
}

function badRequest(message: string) {
  return NextResponse.json({ error: message }, { status: 400 });
}

export async function GET(request: Request) {
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  if (!allowed(staff, 'canReadProducts')) return denied();

  const url = new URL(request.url);
  const q = (url.searchParams.get('q') || '').trim().slice(0, 100);
  const requestedPage = Number.parseInt(url.searchParams.get('page') || '1', 10);
  const page = Number.isFinite(requestedPage) ? Math.max(1, Math.min(requestedPage, 10000)) : 1;
  const [products, categories] = await Promise.all([
    prisma.product.findMany({
      where: q ? { name: { contains: q, mode: 'insensitive' } } : {},
      include: {
        category: { select: { id: true, name: true } },
        variants: { orderBy: [{ color: 'asc' }, { size: 'asc' }] },
        _count: { select: { items: true } },
      },
      orderBy: { createdAt: 'desc' },
      skip: (page - 1) * 50,
      take: 51,
    }),
    prisma.category.findMany({ orderBy: { name: 'asc' }, select: { id: true, name: true, image: true } }),
  ]);

  return NextResponse.json({
    products: products.slice(0, 50),
    categories,
    page,
    hasMore: products.length > 50,
  }, {
    headers: { 'Cache-Control': 'private, no-store, max-age=0' },
  });
}

export async function POST(request: Request) {
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  if (!allowed(staff, 'canCreateProducts')) return denied();

  const parsed = productSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return badRequest('Check the product details and try again.');
  const input = parsed.data;
  const canInventory = allowed(staff, 'canManageInventory');
  if (input.active === true && !allowed(staff, 'canPublishProducts')) return denied();

  if (input.categoryId) {
    const category = await prisma.category.findUnique({ where: { id: input.categoryId }, select: { id: true } });
    if (!category) return badRequest('Choose a valid category.');
  }

  try {
    const product = await prisma.$transaction(async (tx) => {
      const created = await tx.product.create({
        data: {
          name: input.name,
          slug: slugify(input.name) + '-' + shortId(),
          description: input.description || null,
          price: input.price,
          comparePrice: input.comparePrice ?? null,
          stock: canInventory ? input.stock ?? 0 : 0,
          availabilityLabel: input.availabilityLabel || 'Available',
          badge: input.badge || null,
          featured: input.featured ?? false,
          active: input.active === true,
          categoryId: input.categoryId || null,
          images: input.images ?? [],
        },
      });
      if (input.variants?.length) {
        await tx.productVariant.createMany({
          data: input.variants.map((variant) => ({
            ...variant,
            stock: canInventory ? variant.stock : 0,
            image: variant.image || null,
            productId: created.id,
          })),
        });
      }
      return created;
    });
    await audit(staff.email, 'New Product', input.name);
    revalidatePath('/', 'layout');
    revalidatePath('/admin/products');
    return NextResponse.json({ ok: true, product }, { status: 201 });
  } catch (error) {
    console.error('Mobile product creation failed', error);
    return NextResponse.json({ error: 'Could not create this product.' }, { status: 500 });
  }
}

export async function PATCH(request: Request) {
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  const body = await request.json().catch(() => null);
  const id = typeof body?.id === 'string' ? body.id : '';
  if (!id) return badRequest('Product not found.');

  // Authorize the requested operation before looking up the product. This avoids
  // exposing whether a product ID exists to staff without the relevant permission.
  if (body.action === 'inventory') {
    if (!allowed(staff, 'canManageInventory')) return denied();
  } else if (body.action === 'visibility') {
    if (typeof body.active !== 'boolean') return badRequest('Choose a valid product status.');
    const permission = body.active ? 'canPublishProducts' : 'canArchiveProducts';
    if (!allowed(staff, permission)) return denied();
  } else if (!allowed(staff, 'canEditProducts')) {
    return denied();
  }

  const existing = await prisma.product.findUnique({
    where: { id },
    include: { variants: true },
  });
  if (!existing) return NextResponse.json({ error: 'Product not found.' }, { status: 404 });

  if (body.action === 'inventory') {
    const stock = body.stock;
    if (!Number.isInteger(stock) || stock < 0 || stock > 1_000_000_000) return badRequest('Enter a valid stock quantity.');
    await prisma.product.update({ where: { id }, data: { stock } });
    await audit(staff.email, 'Inventory updated', existing.name + ': ' + existing.stock + ' → ' + stock);
    revalidatePath('/', 'layout');
    return NextResponse.json({ ok: true, stock });
  }

  if (body.action === 'visibility') {
    await prisma.product.update({ where: { id }, data: { active: body.active } });
    await audit(staff.email, body.active ? 'Product published' : 'Product archived', existing.name);
    revalidatePath('/', 'layout');
    return NextResponse.json({ ok: true, active: body.active });
  }

  const parsed = productSchema.safeParse(body.product);
  if (!parsed.success) return badRequest('Check the product details and try again.');
  const input = parsed.data;
  const canInventory = allowed(staff, 'canManageInventory');
  if (input.active !== undefined && input.active !== existing.active) {
    if (input.active && !allowed(staff, 'canPublishProducts')) return denied();
    if (!input.active && !allowed(staff, 'canArchiveProducts')) return denied();
  }
  if (input.categoryId) {
    const category = await prisma.category.findUnique({ where: { id: input.categoryId }, select: { id: true } });
    if (!category) return badRequest('Choose a valid category.');
  }

  try {
    await prisma.$transaction(async (tx) => {
      await tx.product.update({
        where: { id },
        data: {
          name: input.name,
          description: input.description === undefined ? existing.description : input.description || null,
          price: input.price,
          comparePrice: input.comparePrice === undefined ? existing.comparePrice : input.comparePrice,
          stock: canInventory ? input.stock ?? existing.stock : existing.stock,
          availabilityLabel: input.availabilityLabel ?? existing.availabilityLabel,
          badge: input.badge === undefined ? existing.badge : input.badge || null,
          featured: input.featured ?? existing.featured,
          active: input.active ?? existing.active,
          categoryId: input.categoryId === undefined ? existing.categoryId : input.categoryId,
          images: input.images ?? existing.images,
        },
      });
      if (input.variants !== undefined) {
        const previousStock = new Map(existing.variants.map((variant) => [
          variant.color + '|' + (variant.size || ''),
          variant.stock,
        ]));
        await tx.productVariant.deleteMany({ where: { productId: id } });
        if (input.variants.length) {
          await tx.productVariant.createMany({
            data: input.variants.map((variant) => ({
              ...variant,
              stock: canInventory
                ? variant.stock
                : previousStock.get(variant.color + '|' + (variant.size || '')) ?? 0,
              image: variant.image || null,
              productId: id,
            })),
          });
        }
      }
    });
    await audit(staff.email, 'Product updated', input.name);
    revalidatePath('/', 'layout');
    revalidatePath('/admin/products');
    revalidatePath('/admin/products/' + id);
    return NextResponse.json({ ok: true });
  } catch (error) {
    console.error('Mobile product update failed', error);
    return NextResponse.json({ error: 'Could not update this product.' }, { status: 500 });
  }
}

export async function DELETE(request: Request) {
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  const url = new URL(request.url);
  const id = url.searchParams.get('id') || '';
  if (!id) return badRequest('Product not found.');
  // DELETE is a destructive endpoint; archive-only staff must use the explicit
  // visibility action instead of probing product IDs through this route.
  if (!allowed(staff, 'canDeleteProducts')) return denied();

  const product = await prisma.product.findUnique({
    where: { id },
    include: { _count: { select: { items: true } } },
  });
  if (!product) return NextResponse.json({ error: 'Product not found.' }, { status: 404 });

  if (product._count.items > 0) {
    if (!allowed(staff, 'canArchiveProducts')) return denied();
    await prisma.product.update({ where: { id }, data: { active: false } });
    await audit(staff.email, 'Product archived (has orders)', product.name);
  } else {
    if (!allowed(staff, 'canDeleteProducts')) return denied();
    await prisma.product.delete({ where: { id } });
    await audit(staff.email, 'Product deleted', product.name);
  }
  revalidatePath('/', 'layout');
  revalidatePath('/admin/products');
  return NextResponse.json({ ok: true, archived: product._count.items > 0 });
}
