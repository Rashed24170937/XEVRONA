'use server';

import crypto from 'crypto';
import { headers } from 'next/headers';
import { redirect } from 'next/navigation';
import { prisma } from '@/lib/prisma';
import { normalizePhone } from '@/lib/format';
import { isOrderTrackRateLimited } from '@/lib/order-track-rate-limit';

export async function trackOrder(formData: FormData) {
  const number = String(formData.get('number') ?? '').trim().toUpperCase();
  const phone = normalizePhone(String(formData.get('phone') ?? ''));

  if (!/^XV[A-Z0-9]{8}$/.test(number) || !phone) {
    redirect('/track?error=invalid');
  }

  const requestHeaders = await headers();
  const ip = requestHeaders.get('x-real-ip')
    || requestHeaders.get('x-forwarded-for')?.split(',')[0]?.trim()
    || 'unknown';

  if (await isOrderTrackRateLimited(ip, number)) {
    redirect('/track?error=limit');
  }

  const order = await prisma.order.findFirst({ where: { number, phone } });
  if (!order) redirect('/track?error=notfound');

  let accessToken = order.accessToken;
  if (!accessToken) {
    const generated = crypto.randomBytes(32).toString('hex');
    await prisma.order.updateMany({
      where: { id: order.id, accessToken: null },
      data: { accessToken: generated },
    });
    const refreshed = await prisma.order.findUnique({ where: { id: order.id }, select: { accessToken: true } });
    accessToken = refreshed?.accessToken ?? null;
  }

  if (!accessToken) redirect('/track?error=notfound');
  redirect(`/order/${encodeURIComponent(order.number)}?token=${encodeURIComponent(accessToken)}`);
}
