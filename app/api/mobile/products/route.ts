import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

export const dynamic = 'force-dynamic';

export async function GET(req: Request) {
  const url = new URL(req.url);
  const q = (url.searchParams.get('q') || '').trim().slice(0, 100);
  const category = (url.searchParams.get('category') || '').trim().slice(0, 80);
  const newOnly = url.searchParams.get('newOnly') === 'true';
  const newArrivalsCutoff = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
  const requestedPage = Number.parseInt(url.searchParams.get('page') || '1', 10);
  const page = Number.isFinite(requestedPage) ? Math.max(1, Math.min(requestedPage, 10000)) : 1;
  const pageSize = 100;

  try {
    const products = await prisma.product.findMany({
      where: {
        active: true,
        ...(q ? { name: { contains: q, mode: 'insensitive' } } : {}),
        ...(category ? { category: { slug: category } } : {}),
        ...(newOnly ? { createdAt: { gte: newArrivalsCutoff } } : {}),
      },
      select: {
        id: true, name: true, slug: true, description: true, price: true,
        comparePrice: true, stock: true, availabilityLabel: true, images: true,
        badge: true, featured: true, createdAt: true,
        category: { select: { name: true, slug: true } },
        variants: { select: { id: true, color: true, size: true, price: true, stock: true, image: true }, orderBy: [{ color: 'asc' }, { size: 'asc' }] },
      },
      orderBy: newOnly
        ? [{ createdAt: 'desc' }, { id: 'asc' }]
        : [{ featured: 'desc' }, { createdAt: 'desc' }, { id: 'asc' }],
      skip: (page - 1) * pageSize,
      take: pageSize,
    });

    return NextResponse.json({ products, currency: 'BDT', page, pageSize, hasMore: products.length === pageSize }, {
      headers: { 'Cache-Control': 'public, s-maxage=60, stale-while-revalidate=300' },
    });
  } catch (error) {
    console.error('Mobile product listing failed', error);
    return NextResponse.json({ error: 'Could not load products.' }, { status: 500 });
  }
}
