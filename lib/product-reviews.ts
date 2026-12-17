import type { PrismaClient } from '@prisma/client';

/** A review is verified only when the authenticated account owns a delivered, paid order containing the product. */
export async function hasVerifiedProductPurchase(
  db: Pick<PrismaClient, 'order'>,
  customerId: string,
  productId: string,
): Promise<boolean> {
  const order = await db.order.findFirst({
    where: {
      customerId,
      status: 'DELIVERED',
      paymentStatus: 'PAID',
      items: { some: { productId } },
    },
    select: { id: true },
  });
  return order !== null;
}
