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
  if (!Number.isFinite(paidAmount) || paidAmount !== order.total || v.currency_type !== 'BDT') {
    console.error('amount mismatch', v.tran_id, v.amount, order.total);
    return null;
  }
  return prisma.order.update({
    where: { id: order.id },
    data: {
      paymentStatus: 'PAID',
      status: order.status === 'PENDING' ? 'CONFIRMED' : order.status,
      gatewayRef: v.bank_tran_id || valId,
    },
  });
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
      return go(`/order/${order?.number || tran}`);
    }
    if ((result === 'fail' || result === 'cancel') && tran) {
      const order = await prisma.order.findUnique({ where: { number: tran } });
      if (order && order.paymentMethod === 'SSLCOMMERZ' && order.paymentStatus === 'UNPAID') {
        await setOrderStatus(order.id, 'CANCELLED');
        await prisma.order.update({ where: { id: order.id }, data: { paymentStatus: 'FAILED' } });
      }
      return go(`/order/${tran}`);
    }
  } catch (e) {
    console.error('payment callback error', e);
  }
  return go('/');
}

export async function GET() {
  return go('/');
}
