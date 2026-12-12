import { requireStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { AdminShell } from '@/components/admin/shell';
import { TestCheckoutForm } from '@/components/admin/test-checkout-form';

export const metadata = { title: 'Safe Test Checkout', robots: { index: false } };

export default async function TestCheckoutPage() {
  const staff = await requireStaff('admin');
  const products = await prisma.product.findMany({
    where: { active: true },
    select: { id: true, name: true, price: true, stock: true },
    orderBy: { name: 'asc' },
  });
  return (
    <AdminShell staff={staff} portal="admin" title="Safe Test Checkout">
      <div className="stack">
        <div className="notice">
          <b>Read-only test mode</b>
          <p>This page is available only to signed-in staff. It checks product availability and delivery totals without creating an order or changing stock.</p>
        </div>
        {products.length
          ? <TestCheckoutForm products={products} />
          : <p className="muted">No active products are available to test.</p>}
      </div>
    </AdminShell>
  );
}
