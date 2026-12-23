import { SignJWT, jwtVerify } from 'jose';
import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { prisma } from './prisma';

export const COOKIE = 'xv_staff';
function getAuthSecret() {
  const value = process.env.AUTH_SECRET;
  if (!value || value.length < 32) throw new Error('AUTH_SECRET must be configured with at least 32 characters');
  return new TextEncoder().encode(value);
}

export async function createStaffSession(staffId: string) {
  const staff = await prisma.staff.findUnique({ where: { id: staffId }, select: { role: true, active: true } });
  if (!staff || !staff.active) throw new Error('Staff account is inactive');
  const token = await new SignJWT({ role: staff.role })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject(staffId)
    .setIssuedAt()
    .setExpirationTime('12h')
    .sign(getAuthSecret());
  (await cookies()).set(COOKIE, token, {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    path: '/',
    maxAge: 60 * 60 * 12,
  });
}

export async function clearStaffSession() {
  (await cookies()).delete(COOKIE);
}

export async function getStaff() {
  const token = (await cookies()).get(COOKIE)?.value;
  if (!token) return null;
  try {
    const { payload } = await jwtVerify(token, getAuthSecret());
    const staff = await prisma.staff.findUnique({ where: { id: String(payload.sub) } });
    return staff && staff.active ? staff : null;
  } catch {
    return null;
  }
}

// Each staff session is confined to its own portal on the server as well as middleware.
export async function requireStaff(portal: 'admin' | 'super' = 'admin') {
  const staff = await getStaff();
  if (!staff) redirect(`/${portal}/login`);
  if (portal === 'super' && staff.role !== 'SUPER_ADMIN') redirect('/admin');
  if (portal === 'admin' && staff.role !== 'ADMIN') redirect('/superadmin');
  return staff;
}

export type AdminPermission =
  | 'canReadOrders'
  | 'canManageOrders'
  | 'canReadCustomers'
  | 'canManageAnnouncements';

export async function requireAdminPermission(permission: AdminPermission) {
  const staff = await requireStaff('admin');
  if (!staff[permission]) redirect('/admin?error=access');
  return staff;
}

export type ProductPermission =
  | 'canReadProducts'
  | 'canCreateProducts'
  | 'canEditProducts'
  | 'canPublishProducts'
  | 'canArchiveProducts'
  | 'canDeleteProducts'
  | 'canManageInventory';

export async function requireProductPermission(permission: ProductPermission) {
  const staff = await requireStaff('admin');
  if (staff.role !== 'SUPER_ADMIN' && !staff[permission]) {
    redirect('/admin?error=product-access');
  }
  return staff;
}

export async function requireAnyProductPermission(...permissions: ProductPermission[]) {
  const staff = await requireStaff('admin');
  if (staff.role !== 'SUPER_ADMIN' && !permissions.some((permission) => staff[permission])) {
    redirect('/admin?error=product-access');
  }
  return staff;
}
