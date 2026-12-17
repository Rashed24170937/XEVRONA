import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { GET } from '../app/api/mobile/products/[productId]/reviews/route';
import { prisma } from '../lib/prisma';
import { hasVerifiedProductPurchase } from '../lib/product-reviews';

test('product review eligibility and public review listing persist safely in PostgreSQL', async () => {
  const suffix = randomUUID();
  const customerEmail = `review-owner-${suffix}@xevrona-ci.invalid`;
  const otherEmail = `review-other-${suffix}@xevrona-ci.invalid`;
  const orderNumbers = [
    `RV-PAID-${suffix}`,
    `RV-UNPAID-${suffix}`,
    `RV-PENDING-${suffix}`,
    `RV-OTHER-${suffix}`,
  ];

  let productId: string | undefined;
  let customerId: string | undefined;
  let otherCustomerId: string | undefined;

  try {
    const product = await prisma.product.create({
      data: {
        name: 'Review integration product',
        slug: `review-integration-${suffix}`,
        price: 1250,
        stock: 10,
        images: [],
        active: true,
      },
      select: { id: true },
    });
    productId = product.id;

    const customer = await prisma.customer.create({
      data: { email: customerEmail, name: 'Review Owner' },
      select: { id: true },
    });
    customerId = customer.id;

    const otherCustomer = await prisma.customer.create({
      data: { email: otherEmail, name: 'Other Customer' },
      select: { id: true },
    });
    otherCustomerId = otherCustomer.id;

    async function createOrder(
      number: string,
      ownerId: string,
      status: 'DELIVERED' | 'PENDING',
      paymentStatus: 'PAID' | 'UNPAID',
      email: string,
    ) {
      return prisma.order.create({
        data: {
          number,
          customerId: ownerId,
          name: 'Review Test',
          phone: '01700000000',
          email,
          address: 'CI test address',
          district: 'Dhaka',
          area: 'INSIDE_DHAKA',
          subtotal: 1250,
          shipping: 0,
          total: 1250,
          status,
          paymentMethod: 'COD',
          paymentStatus,
          items: {
            create: [{ productId, name: 'Review integration product', price: 1250, qty: 1 }],
          },
        },
        select: { id: true },
      });
    }

    await createOrder(orderNumbers[0], customer.id, 'DELIVERED', 'PAID', customerEmail);
    await createOrder(orderNumbers[1], customer.id, 'DELIVERED', 'UNPAID', customerEmail);
    await createOrder(orderNumbers[2], customer.id, 'PENDING', 'PAID', customerEmail);
    // Even a matching checkout email must not make another account's order eligible.
    await createOrder(orderNumbers[3], otherCustomer.id, 'DELIVERED', 'PAID', customerEmail);

    assert.equal(await hasVerifiedProductPurchase(prisma, customer.id, product.id), true);
    assert.equal(await hasVerifiedProductPurchase(prisma, 'missing-customer', product.id), false);
    assert.equal(await hasVerifiedProductPurchase(prisma, otherCustomer.id, product.id), true);

    // The other account is eligible for its own order, but not for the first account.
    // Remove its qualifying order to isolate the cross-account email spoofing case.
    await prisma.order.deleteMany({ where: { number: orderNumbers[3] } });
    assert.equal(await hasVerifiedProductPurchase(prisma, otherCustomer.id, product.id), false);

    const firstReview = await prisma.productReview.upsert({
      where: { productId_customerId: { productId: product.id, customerId: customer.id } },
      create: {
        productId: product.id,
        customerId: customer.id,
        rating: 5,
        comment: 'Initial review',
        verifiedPurchase: true,
      },
      update: {},
      select: { id: true, rating: true, verifiedPurchase: true },
    });
    const updatedReview = await prisma.productReview.upsert({
      where: { productId_customerId: { productId: product.id, customerId: customer.id } },
      create: {
        productId: product.id,
        customerId: customer.id,
        rating: 4,
        comment: 'Updated review',
        verifiedPurchase: true,
      },
      update: { rating: 4, comment: 'Updated review', verifiedPurchase: true },
      select: { id: true, rating: true, verifiedPurchase: true },
    });

    assert.equal(updatedReview.id, firstReview.id);
    assert.equal(updatedReview.rating, 4);
    assert.equal(updatedReview.verifiedPurchase, true);
    assert.equal(await prisma.productReview.count({ where: { productId: product.id } }), 1);

    const response = await GET(
      new Request(`http://localhost/api/mobile/products/${product.id}/reviews`),
      { params: Promise.resolve({ productId: product.id }) },
    );
    assert.equal(response.status, 200);
    const body = await response.json() as {
      averageRating: number;
      reviewCount: number;
      reviews: Array<{ rating: number; verifiedPurchase: boolean; customer: { name: string }; email?: string }>;
    };
    assert.equal(body.averageRating, 4);
    assert.equal(body.reviewCount, 1);
    assert.equal(body.reviews.length, 1);
    assert.equal(body.reviews[0].rating, 4);
    assert.equal(body.reviews[0].verifiedPurchase, true);
    assert.equal(body.reviews[0].customer.name, 'Review Owner');
    assert.equal('email' in body.reviews[0], false);

    const inactive = await prisma.product.update({
      where: { id: product.id },
      data: { active: false },
      select: { id: true },
    });
    const inactiveResponse = await GET(
      new Request(`http://localhost/api/mobile/products/${inactive.id}/reviews`),
      { params: Promise.resolve({ productId: inactive.id }) },
    );
    assert.equal(inactiveResponse.status, 404);
  } finally {
    await prisma.order.deleteMany({ where: { number: { in: orderNumbers } } });
    if (productId) await prisma.product.deleteMany({ where: { id: productId } });
    if (customerId) await prisma.customer.deleteMany({ where: { id: customerId } });
    if (otherCustomerId) await prisma.customer.deleteMany({ where: { id: otherCustomerId } });
  }
});
