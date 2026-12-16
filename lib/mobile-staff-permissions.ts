export type MobileProductPermission =
  | 'canReadProducts'
  | 'canCreateProducts'
  | 'canEditProducts'
  | 'canPublishProducts'
  | 'canArchiveProducts'
  | 'canDeleteProducts'
  | 'canManageInventory';

export type MobileStaffPermissionState = {
  role: string;
  canReadOrders?: boolean;
  canManageOrders?: boolean;
} & Partial<Record<MobileProductPermission, boolean>>;

export function hasMobileStaffPermission(
  staff: MobileStaffPermissionState,
  permission: MobileProductPermission,
): boolean {
  return staff.role === 'SUPER_ADMIN' || staff[permission] === true;
}

export function canReadStaffOrders(staff: MobileStaffPermissionState): boolean {
  return staff.role === 'SUPER_ADMIN' ||
    staff.canReadOrders === true ||
    staff.canManageOrders === true;
}

export function canManageStaffOrders(staff: MobileStaffPermissionState): boolean {
  return staff.role === 'SUPER_ADMIN' || staff.canManageOrders === true;
}
