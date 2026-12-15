import crypto from 'crypto';
import { prisma } from './prisma';

const WINDOW_MS = 15 * 60 * 1000;
const IP_LIMIT = 30;
const ORDER_LIMIT = 5;

function keyFor(value: string) {
  const secret = process.env.AUTH_SECRET;
  if (!secret || secret.length < 32) throw new Error('AUTH_SECRET is not configured');
  return crypto.createHmac('sha256', secret).update(value).digest('hex');
}

export async function isOrderTrackRateLimited(ip: string, orderNumber: string) {
  const now = new Date();
  const windowStart = new Date(Math.floor(now.getTime() / WINDOW_MS) * WINDOW_MS);
  const ipKey = `ip:${keyFor(ip)}`;
  const orderKey = `order:${keyFor(`${ip}:${orderNumber}`)}`;

  const counts = await prisma.$transaction(async (tx) => {
    const [ipRows, orderRows] = await Promise.all([
      tx.$queryRaw<Array<{ attempts: number }>>`
        INSERT INTO "OrderTrackRateLimit" ("key", "windowStart", "attempts")
        VALUES (${ipKey}, ${windowStart}, 1)
        ON CONFLICT ("key") DO UPDATE
        SET "attempts" = CASE
          WHEN "OrderTrackRateLimit"."windowStart" = EXCLUDED."windowStart"
          THEN "OrderTrackRateLimit"."attempts" + 1
          ELSE 1
        END,
        "windowStart" = EXCLUDED."windowStart"
        RETURNING "attempts"
      `,
      tx.$queryRaw<Array<{ attempts: number }>>`
        INSERT INTO "OrderTrackRateLimit" ("key", "windowStart", "attempts")
        VALUES (${orderKey}, ${windowStart}, 1)
        ON CONFLICT ("key") DO UPDATE
        SET "attempts" = CASE
          WHEN "OrderTrackRateLimit"."windowStart" = EXCLUDED."windowStart"
          THEN "OrderTrackRateLimit"."attempts" + 1
          ELSE 1
        END,
        "windowStart" = EXCLUDED."windowStart"
        RETURNING "attempts"
      `,
    ]);
    await tx.orderTrackRateLimit.deleteMany({
      where: { windowStart: { lt: new Date(now.getTime() - 24 * 60 * 60 * 1000) } },
    });
    return { ip: ipRows[0]?.attempts ?? IP_LIMIT + 1, order: orderRows[0]?.attempts ?? ORDER_LIMIT + 1 };
  });

  return counts.ip > IP_LIMIT || counts.order > ORDER_LIMIT;
}
