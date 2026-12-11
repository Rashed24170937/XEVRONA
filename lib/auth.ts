import { SignJWT, jwtVerify } from 'jose';
import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { prisma } from './prisma';

export const COOKIE = 'xv_staff';
const secret = new TextEncoder().encode(process.env.AUTH_SECRET || 'dev-only-secret-change-me-before-deploy');

export async function createStaffSession(staffId: string) {
  const token = await new SignJWT({})
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject(staffId)
    .setIssuedAt()
    .setExpirationTime('12h')
    .sign(secret);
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
    const { payload } = await jwtVerify(token, secret);
    const staff = await prisma.staff.findUnique({ where: { id: String(payload.sub) } });
    return staff && staff.active ? staff : null;
  } catch {
    return null;
  }
}

// portal = 'super' means only Super Admin can enter
export async function requireStaff(portal: 'admin' | 'super' = 'admin') {
  const staff = await getStaff();
  if (!staff) redirect(`/${portal}/login`);
  if (portal === 'super' && staff.role !== 'SUPER_ADMIN') redirect('/admin');
  return staff;
}
