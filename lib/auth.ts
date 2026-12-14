import { SignJWT, jwtVerify } from 'jose';
import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { prisma } from './prisma';

export const COOKIE = process.env.NODE_ENV === 'production' ? '__Host-xv_staff' : 'xv_staff';
const STEP_UP_COOKIE = process.env.NODE_ENV === 'production' ? '__Host-xv_staff_stepup' : 'xv_staff_stepup';
const SESSION_ISSUER = 'xevrona';
const SESSION_AUDIENCE = 'xevrona-staff';

function getAuthSecret() {
  const value = process.env.AUTH_SECRET;
  if (!value || value.length < 32) throw new Error('AUTH_SECRET must be configured with at least 32 characters');
  return new TextEncoder().encode(value);
}

export async function createStaffSession(staffId: string) {
  const staff = await prisma.staff.findUnique({
    where: { id: staffId },
    select: { role: true, active: true, sessionVersion: true },
  });
  if (!staff || !staff.active) throw new Error('Staff account is inactive');

  const token = await new SignJWT({ role: staff.role, ver: staff.sessionVersion, authAt: Math.floor(Date.now() / 1000) })
    .setProtectedHeader({ alg: 'HS256' })
    .setIssuer(SESSION_ISSUER)
    .setAudience(SESSION_AUDIENCE)
    .setSubject(staffId)
    .setIssuedAt()
    .setExpirationTime('30m')
    .sign(getAuthSecret());

  const jar = await cookies();
  jar.delete(STEP_UP_COOKIE);
  jar.set(COOKIE, token, {
    httpOnly: true,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    path: '/',
    maxAge: 60 * 30,
  });
}

export async function createStaffStepUp(staffId: string, sessionVersion: number) {
  const token = await new SignJWT({ typ: 'staff-step-up', ver: sessionVersion })
    .setProtectedHeader({ alg: 'HS256' })
    .setIssuer(SESSION_ISSUER)
    .setAudience('xevrona-staff-step-up')
    .setSubject(staffId)
    .setIssuedAt()
    .setExpirationTime('5m')
    .sign(getAuthSecret());
  (await cookies()).set(STEP_UP_COOKIE, token, {
    httpOnly: true, secure: process.env.NODE_ENV === 'production', sameSite: 'strict', path: '/', maxAge: 5 * 60,
  });
}

export async function hasRecentStaffStepUp(staffId: string, sessionVersion: number) {
  const token = (await cookies()).get(STEP_UP_COOKIE)?.value;
  if (!token) return false;
  try {
    const { payload } = await jwtVerify(token, getAuthSecret(), {
      algorithms: ['HS256'], issuer: SESSION_ISSUER, audience: 'xevrona-staff-step-up',
    });
    return payload.typ === 'staff-step-up' && payload.sub === staffId && payload.ver === sessionVersion;
  } catch { return false; }
}

export async function clearStaffSession() {
  const jar = await cookies();
  jar.delete(COOKIE);
  jar.delete(STEP_UP_COOKIE);
}

export async function getStaff() {
  const token = (await cookies()).get(COOKIE)?.value;
  if (!token) return null;
  try {
    const { payload } = await jwtVerify(token, getAuthSecret(), {
      algorithms: ['HS256'],
      issuer: SESSION_ISSUER,
      audience: SESSION_AUDIENCE,
    });
    if (!payload.sub || typeof payload.ver !== 'number' || !Number.isInteger(payload.ver) || typeof payload.authAt !== 'number' || Math.floor(Date.now() / 1000) - payload.authAt > 12 * 60 * 60) return null;
    const staff = await prisma.staff.findUnique({ where: { id: String(payload.sub) } });
    return staff && staff.active && staff.sessionVersion === payload.ver ? staff : null;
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

export async function requireProductManager() {
  const staff = await requireStaff('admin');
  if (staff.role !== 'SUPER_ADMIN' && !staff.canManageProducts) redirect('/admin?error=product-access');
  return staff;
}
