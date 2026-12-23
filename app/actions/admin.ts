'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import type { OrderStatus, PaymentStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { requireAdminPermission, requireProductPermission, requireStaff } from '@/lib/auth';
import { audit } from '@/lib/audit';
import { setOrderStatus } from '@/lib/orders';
import { shortId, slugify } from '@/lib/format';

const str = (fd: FormData, k: string) => String(fd.get(k) ?? '').trim();
const num = (fd: FormData, k: string) => Math.max(0, Math.round(Number(str(fd, k)) || 0));

export async function saveProduct(fd: FormData) {
  const id = str(fd, 'id');
  const staff = await requireProductPermission(id ? 'canEditProducts' : 'canCreateProducts');
  const existing = id ? await prisma.product.findUnique({ where: { id } }) : null;
  if (id && !existing) return;
  const back = `/admin/products/${id || 'new'}`;
  const canInventory = staff.role === 'SUPER_ADMIN' || staff.canManageInventory;
  const canPublish = staff.role === 'SUPER_ADMIN' || staff.canPublishProducts;
  const canArchive = staff.role === 'SUPER_ADMIN' || staff.canArchiveProducts;

  const requestedActive = fd.get('active') === 'on';
  let active = existing?.active ?? false;
  if (!existing) {
    if (requestedActive && !canPublish) redirect(`${back}?error=${encodeURIComponent('You do not have permission to publish products')}`);
    active = requestedActive && canPublish;
  } else if (fd.has('active') && requestedActive !== existing.active) {
    if (requestedActive && !canPublish) redirect(`${back}?error=${encodeURIComponent('You do not have permission to publish products')}`);
    if (!requestedActive && !canArchive) redirect(`${back}?error=${encodeURIComponent('You do not have permission to archive products')}`);
    active = requestedActive;
  }

  const images = str(fd, 'images').split('\n').map((s) => s.trim()).filter((s) => /^(https?:\/\/|\/)/.test(s));
  const data = {
    name: str(fd, 'name'),
    description: str(fd, 'description') || null,
    price: num(fd, 'price'),
    comparePrice: num(fd, 'comparePrice') || null,
    purchaseCost: staff.role === 'SUPER_ADMIN' ? num(fd, 'purchaseCost') : (existing?.purchaseCost ?? 0),
    stock: canInventory ? num(fd, 'stock') : (existing?.stock ?? 0),
    lowStockThreshold: canInventory ? Math.min(1000000, num(fd, 'lowStockThreshold')) : (existing?.lowStockThreshold ?? 5),
    availabilityLabel: str(fd, 'availabilityLabel').slice(0, 40) || 'Available',
    badge: str(fd, 'badge') || null,
    featured: fd.get('featured') === 'on',
    active,
    categoryId: str(fd, 'categoryId') || null,
    images,
  };
  if (data.name.length < 2) redirect(`${back}?error=${encodeURIComponent('Enter a product name')}`);
  if (data.price < 1) redirect(`${back}?error=${encodeURIComponent('Price must be greater than 0')}`);

  const variantLines = fd.has('variants') ? str(fd, 'variants').split('\n').map((line) => line.trim()).filter(Boolean) : undefined;
  const variants = variantLines?.map((line) => {
    const [colorRaw, sizeRaw, priceRaw, stockRaw, imageRaw] = line.split('|').map((part) => part.trim());
    const price = Number(priceRaw);
    const stock = Number(stockRaw);
    const image = imageRaw || null;
    if (!colorRaw || colorRaw.length > 40 || !Number.isInteger(price) || price < 1 || !Number.isInteger(stock) || stock < 0 || (image && !(image.startsWith('https://') || image.startsWith('http://') || image.startsWith('/')))) {
      redirect(back + '?error=' + encodeURIComponent('Invalid variant. Use Colour | Size | Price | Stock | Image URL'));
    }
    return { color: colorRaw, size: sizeRaw || null, price, stock, image };
  });
  if (id && existing) {
    await prisma.$transaction(async (tx) => {
      await tx.product.update({ where: { id }, data });
      if (canInventory && existing.stock !== data.stock) {
        await tx.inventoryMovement.create({ data: {
          productId: id, productName: existing.name, movementType: 'ADJUSTMENT',
          quantityDelta: data.stock - existing.stock, stockBefore: existing.stock, stockAfter: data.stock,
          reason: 'Manual stock adjustment', actor: staff.email,
        } });
      }
      if (variants) {
        await tx.productVariant.deleteMany({ where: { productId: id } });
        if (variants.length) await tx.productVariant.createMany({ data: variants.map((variant) => ({ ...variant, productId: id })) });
      }
    });
    await audit(staff.email, 'Product updated', data.name);
  } else {
    const created = await prisma.product.create({ data: { ...data, slug: slugify(data.name) + '-' + shortId() } });
    if (data.stock > 0) await prisma.inventoryMovement.create({ data: {
      productId: created.id, productName: created.name, movementType: 'INITIAL',
      quantityDelta: data.stock, stockBefore: 0, stockAfter: data.stock,
      reason: 'Initial stock', actor: staff.email,
    } });
    if (variants?.length) await prisma.productVariant.createMany({ data: variants.map((variant) => ({ ...variant, productId: created.id })) });
    await audit(staff.email, 'New Product', data.name);
  }
  revalidatePath('/', 'layout');
  if (!id && staff.role !== 'SUPER_ADMIN' && !staff.canReadProducts) redirect('/admin?success=product-created');
  redirect('/admin/products');
}

export async function updateProductInventory(fd: FormData) {
  const staff = await requireProductPermission('canManageInventory');
  const id = str(fd, 'id');
  const product = await prisma.product.findUnique({ where: { id } });
  if (!product) return;
  const rawStockText = str(fd, 'stock');
  const rawStock = Number(rawStockText);
  if (!rawStockText || !Number.isInteger(rawStock) || rawStock < 0 || rawStock > 1_000_000_000) {
    redirect(`/admin/products/${id}?error=${encodeURIComponent('Enter a valid stock quantity')}`);
  }
  await prisma.$transaction(async (tx) => {
    await tx.product.update({ where: { id }, data: { stock: rawStock } });
    if (rawStock !== product.stock) await tx.inventoryMovement.create({ data: {
      productId: id, productName: product.name, movementType: 'ADJUSTMENT',
      quantityDelta: rawStock - product.stock, stockBefore: product.stock, stockAfter: rawStock,
      reason: 'Manual stock adjustment', actor: staff.email,
    } });
  });
  await audit(staff.email, 'Inventory updated', `${product.name}: ${product.stock} → ${rawStock}`);
  revalidatePath('/', 'layout');
  revalidatePath(`/admin/products/${id}`);
}

export async function updateProductVisibility(fd: FormData) {
  const id = str(fd, 'id');
  const active = fd.get('active') === 'on';
  const staff = await requireProductPermission(active ? 'canPublishProducts' : 'canArchiveProducts');
  const product = await prisma.product.findUnique({ where: { id } });
  if (!product) return;
  if (product.active === active) return;
  await prisma.product.update({ where: { id }, data: { active } });
  await audit(staff.email, active ? 'Product published' : 'Product archived', product.name);
  revalidatePath('/', 'layout');
  revalidatePath(`/admin/products/${id}`);
}

export async function deleteProduct(fd: FormData) {
  const id = str(fd, 'id');
  const p = await prisma.product.findUnique({ where: { id }, include: { _count: { select: { items: true } } } });
  if (!p) return;
  const staff = await requireProductPermission(p._count.items > 0 ? 'canArchiveProducts' : 'canDeleteProducts');
  if (p._count.items > 0) {
    await prisma.product.update({ where: { id }, data: { active: false } });
    await audit(staff.email, 'Product archived (has orders)', p.name);
  } else {
    await prisma.product.delete({ where: { id } });
    await audit(staff.email, 'Product deleted', p.name);
  }
  revalidatePath('/', 'layout');
}

export async function saveCategory(fd: FormData) {
  const id = str(fd, 'id');
  const staff = await requireProductPermission(id ? 'canEditProducts' : 'canCreateProducts');
  const name = str(fd, 'name');
  if (name.length < 2) return;
  const image = str(fd, 'image') || null;

  if (id) {
    const existing = await prisma.category.findUnique({ where: { id } });
    if (!existing) return;
    const duplicate = await prisma.category.findUnique({ where: { name } });
    if (duplicate && duplicate.id !== id) return;
    await prisma.category.update({ where: { id }, data: { name, image } });
    await audit(staff.email, 'Category updated', name);
  } else {
    const exists = await prisma.category.findUnique({ where: { name } });
    if (!exists) {
      await prisma.category.create({ data: { name, image, slug: `${slugify(name)}-${shortId()}` } });
      await audit(staff.email, 'New Category', name);
    }
  }
  revalidatePath('/', 'layout');
  revalidatePath('/admin/categories');
  revalidatePath('/super/categories');
}
export async function deleteCategory(fd: FormData) {
  const staff = await requireProductPermission('canDeleteProducts');
  const c = await prisma.category.delete({ where: { id: str(fd, 'id') } });
  await audit(staff.email, 'Category deleted', c.name);
  revalidatePath('/', 'layout');
}

export async function updateOrder(fd: FormData) {
  const staff = await requireAdminPermission('canManageOrders');
  const id = str(fd, 'id');
  await setOrderStatus(id, str(fd, 'status') as OrderStatus);
  const order = await prisma.order.update({
    where: { id },
    data: {
      paymentStatus: str(fd, 'paymentStatus') as PaymentStatus,
      courier: str(fd, 'courier') || null,
      trackingCode: str(fd, 'trackingCode') || null,
      adminNote: str(fd, 'adminNote') || null,
    },
  });
  await audit(staff.email, 'Order updated', `${order.number} → ${order.status}/${order.paymentStatus}`);
  revalidatePath(`/admin/orders/${id}`);
  revalidatePath('/admin/orders');
}
