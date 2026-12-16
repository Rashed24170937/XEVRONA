import { NextResponse } from 'next/server';
import { getStaff } from '@/lib/auth';
import { canManageStaffOrders, canReadStaffOrders, hasMobileStaffPermission } from '@/lib/mobile-staff-permissions';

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
      canReadProducts: hasMobileStaffPermission(staff, 'canReadProducts'),
      canCreateProducts: hasMobileStaffPermission(staff, 'canCreateProducts'),
      canEditProducts: hasMobileStaffPermission(staff, 'canEditProducts'),
      canPublishProducts: hasMobileStaffPermission(staff, 'canPublishProducts'),
      canArchiveProducts: hasMobileStaffPermission(staff, 'canArchiveProducts'),
      canDeleteProducts: hasMobileStaffPermission(staff, 'canDeleteProducts'),
      canManageInventory: hasMobileStaffPermission(staff, 'canManageInventory'),
      canReadOrders: canReadStaffOrders(staff),
      canManageOrders: canManageStaffOrders(staff),
    },
  }, {
    headers: { 'Cache-Control': 'private, no-store, max-age=0' },
  });
}
