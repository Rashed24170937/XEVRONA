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
      canReadProducts: staff.role === 'SUPER_ADMIN' || staff.canReadProducts || staff.canManageProducts,
      canCreateProducts: staff.role === 'SUPER_ADMIN' || staff.canCreateProducts || staff.canManageProducts,
      canEditProducts: staff.role === 'SUPER_ADMIN' || staff.canEditProducts || staff.canManageProducts,
      canPublishProducts: staff.role === 'SUPER_ADMIN' || staff.canPublishProducts || staff.canManageProducts,
      canArchiveProducts: staff.role === 'SUPER_ADMIN' || staff.canArchiveProducts || staff.canManageProducts,
      canDeleteProducts: staff.role === 'SUPER_ADMIN' || staff.canDeleteProducts || staff.canManageProducts,
      canManageInventory: staff.role === 'SUPER_ADMIN' || staff.canManageInventory || staff.canManageProducts,
    },
  }, {
    headers: { 'Cache-Control': 'private, no-store, max-age=0' },
  });
}
