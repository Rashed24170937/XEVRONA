import { NextResponse } from 'next/server';
import { prisma } from '@/lib/prisma';
import { setOrderStatus } from '@/lib/orders';
import { validateSslPayment } from '@/lib/sslcommerz';
import { siteUrl } from '@/lib/format';

const go = (path: string) => NextResponse.redirect(new URL(path, siteUrl()), 303);

// SSLCommerz successful payments are verified server-side before the order is marked PAID
async function settle(valId: string) {
  const v = await validateSslPayment(valId);
  if (v.status !== 'VALID' && v.status !== 'VALIDATED') return null;
  const order = await prisma.order.findUnique({ where: { number: v.tran_id } });
  if (!order) return null;
  if (order.paymentStatus === 'PAID') return order;
  const paidAmount = Number(v.amount);
  if (
    order.paymentMethod !== 'SSLCOMMERZ' ||
    v.tran_id !== order.number ||
    !Number.isFinite(paidAmount) ||
    paidAmount !== order.total ||
    v.currency_type !== 'BDT' ||
    v.store_id !== process.env.SSLCZ_STORE_ID
  ) {
    console.error('payment validation mismatch', v.tran_id);
    return null;
  }
  const settled = await prisma.order.updateMany({
    where: { id: order.id, paymentMethod: 'SSLCOMMERZ', paymentStatus: 'UNPAID' },
    data: {
      paymentStatus: 'PAID',
      status: order.status === 'PENDING' ? 'CONFIRMED' : order.status,
      gatewayRef: v.bank_tran_id || valId,
    },
  });
  if (settled.count === 1) return prisma.order.findUnique({ where: { id: order.id } });
  const latest = await prisma.order.findUnique({ where: { id: order.id } });
  return latest?.paymentStatus === 'PAID' ? latest : null;
}

export async function POST(req: Request, { params }: { params: Promise<{ result: string }> }) {
  const { result } = await params;
  const form = await req.formData().catch(() => null);
  const tran = String(form?.get('tran_id') || '');
  const valId = String(form?.get('val_id') || '');

  try {
    if (result === 'success' || result === 'ipn') {
      const order = valId ? await settle(valId) : null;
      if (result === 'ipn') return new Response('OK');
      const target = order || (tran ? await prisma.order.findUnique({ where: { number: tran } }) : null);
      return target?.accessToken
        ? go(`/order/${target.number}?token=${encodeURIComponent(target.accessToken)}`)
        : go('/track');
    }
    if ((result === 'fail' || result === 'cancel') && tran) {
      const order = await prisma.order.findUnique({ where: { number: tran } });
      if (order && order.paymentMethod === 'SSLCOMMERZ' && order.paymentStatus === 'UNPAID') {
        const failed = await prisma.order.updateMany({
          where: { id: order.id, paymentMethod: 'SSLCOMMERZ', paymentStatus: 'UNPAID' },
          data: { paymentStatus: 'FAILED' },
        });
        if (failed.count === 1) await setOrderStatus(order.id, 'CANCELLED');
      }
      const latest = await prisma.order.findUnique({ where: { number: tran } });
      return latest?.accessToken
        ? go(`/order/${latest.number}?token=${encodeURIComponent(latest.accessToken)}`)
        : go('/track');
    }
  } catch (e) {
    console.error('payment callback error', e);
  }
  return go('/');
}

export async function GET() {
  return go('/');
}
