import { NextResponse } from 'next/server';
import { getStaff } from '@/lib/auth';

export const dynamic = 'force-dynamic';

export async function GET() {
  const staff = await getStaff();
  if (!staff) {
    return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  }

  return NextResponse.json({
    staff: {
      id: staff.id,
      name: staff.name,
      email: staff.email,
      image: staff.image,
      role: staff.role,
      active: staff.active,
    },
    permissions: {
      canReadProducts: staff.role === 'SUPER_ADMIN' || staff.canReadProducts,
      canCreateProducts: staff.role === 'SUPER_ADMIN' || staff.canCreateProducts,
      canEditProducts: staff.role === 'SUPER_ADMIN' || staff.canEditProducts,
      canPublishProducts: staff.role === 'SUPER_ADMIN' || staff.canPublishProducts,
      canArchiveProducts: staff.role === 'SUPER_ADMIN' || staff.canArchiveProducts,
      canDeleteProducts: staff.role === 'SUPER_ADMIN' || staff.canDeleteProducts,
      canManageInventory: staff.role === 'SUPER_ADMIN' || staff.canManageInventory,
      canReadOrders: staff.role === 'SUPER_ADMIN' || staff.canReadOrders || staff.canManageOrders,
      canManageOrders: staff.role === 'SUPER_ADMIN' || staff.canManageOrders,
    },
  }, {
    headers: { 'Cache-Control': 'private, no-store, max-age=0' },
  });
}
