import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';

export const dynamic = 'force-dynamic';

export async function GET(req: Request) {
  const url = new URL(req.url);
  const q = (url.searchParams.get('q') || '').trim().slice(0, 100);
  const category = (url.searchParams.get('category') || '').trim().slice(0, 80);

  try {
    const products = await prisma.product.findMany({
      where: {
        active: true,
        ...(q ? { name: { contains: q, mode: 'insensitive' } } : {}),
        ...(category ? { category: { slug: category } } : {}),
      },
      select: {
        id: true, name: true, slug: true, description: true, price: true,
        comparePrice: true, stock: true, availabilityLabel: true, images: true,
        badge: true, featured: true,
        category: { select: { name: true, slug: true } },
        variants: { select: { id: true, color: true, size: true, price: true, stock: true, image: true }, orderBy: [{ color: 'asc' }, { size: 'asc' }] },
      },
      orderBy: [{ featured: 'desc' }, { createdAt: 'desc' }],
      take: 100,
    });

    return NextResponse.json({ products, currency: 'BDT' }, {
      headers: { 'Cache-Control': 'public, s-maxage=60, stale-while-revalidate=300' },
    });
  } catch (error) {
    console.error('Mobile product listing failed', error);
    return NextResponse.json({ error: 'Could not load products.' }, { status: 500 });
  }
}
