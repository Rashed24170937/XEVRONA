import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer, normalizeEmail } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';

export const dynamic = 'force-dynamic';

type RouteContext = { params: Promise<{ productId: string }> };

const reviewSchema = z.object({
  rating: z.number().int().min(1).max(5),
  comment: z.string().trim().max(1000).optional().nullable(),
});

export async function GET(_req: Request, { params }: RouteContext) {
  const { productId } = await params;
  if (!productId || productId.length > 80) {
    return NextResponse.json({ error: 'Invalid product.' }, { status: 400 });
  }

  try {
    const product = await prisma.product.findFirst({
      where: { id: productId, active: true },
      select: { id: true },
    });
    if (!product) {
      return NextResponse.json({ error: 'Product not found.' }, { status: 404 });
    }

    const [reviews, aggregate] = await Promise.all([
      prisma.productReview.findMany({
        where: { productId },
        select: {
          id: true,
          rating: true,
          comment: true,
          verifiedPurchase: true,
          createdAt: true,
          customer: { select: { name: true, image: true } },
        },
        orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
        take: 50,
      }),
      prisma.productReview.aggregate({
        where: { productId },
        _avg: { rating: true },
        _count: { _all: true },
      }),
    ]);

    return NextResponse.json({
      averageRating: aggregate._avg.rating ?? 0,
      reviewCount: aggregate._count._all,
      reviews,
    }, {
      headers: { 'Cache-Control': 'private, no-store' },
    });
  } catch (error) {
    console.error('Product reviews could not be loaded', error);
    return NextResponse.json({ error: 'Could not load product reviews.' }, { status: 500 });
  }
}

export async function POST(req: Request, { params }: RouteContext) {
  const customer = await getCustomer();
  if (!customer) {
    return NextResponse.json({ error: 'Please sign in to write a review.' }, { status: 401 });
  }

  const { productId } = await params;
  if (!productId || productId.length > 80) {
    return NextResponse.json({ error: 'Invalid product.' }, { status: 400 });
  }

  const parsed = reviewSchema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Choose a rating from 1 to 5 and check your review.' }, { status: 400 });
  }

  try {
    const product = await prisma.product.findFirst({
      where: { id: productId, active: true },
      select: { id: true },
    });
    if (!product) {
      return NextResponse.json({ error: 'Product not found.' }, { status: 404 });
    }

    // Only a completed delivery linked to the signed-in customer's email can
    // authorize a verified review. Never trust a client-supplied customer ID.
    const deliveredOrder = await prisma.order.findFirst({
      where: {
        email: { equals: normalizeEmail(customer.email), mode: 'insensitive' },
        status: 'DELIVERED',
        items: { some: { productId } },
      },
      select: { id: true },
    });
    if (!deliveredOrder) {
      return NextResponse.json({
        error: 'A delivered order for this product is required before reviewing it.',
      }, { status: 403 });
    }

    const review = await prisma.productReview.upsert({
      where: { productId_customerId: { productId, customerId: customer.id } },
      create: {
        productId,
        customerId: customer.id,
        rating: parsed.data.rating,
        comment: parsed.data.comment?.trim() || null,
        verifiedPurchase: true,
      },
      update: {
        rating: parsed.data.rating,
        comment: parsed.data.comment?.trim() || null,
        verifiedPurchase: true,
      },
      select: {
        id: true,
        rating: true,
        comment: true,
        verifiedPurchase: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    return NextResponse.json({ ok: true, review }, { status: 200 });
  } catch (error) {
    console.error('Product review could not be saved', error);
    return NextResponse.json({ error: 'Could not save your review.' }, { status: 500 });
  }
}
