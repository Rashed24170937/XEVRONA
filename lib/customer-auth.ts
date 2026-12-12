import crypto from 'crypto';
import { SignJWT, jwtVerify } from 'jose';
import { cookies } from 'next/headers';
import { prisma } from './prisma';

const COOKIE = 'xv_customer';
const secret = () => {
  const v = process.env.AUTH_SECRET;
  if (!v || v.length < 32) throw new Error('AUTH_SECRET is not configured');
  return new TextEncoder().encode(v);
};
export const normalizeEmail = (v: string) => v.trim().toLowerCase();
export const customerCodeHash = (email: string, code: string) =>
  crypto.createHash('sha256').update(`${email}:${code}:${process.env.AUTH_SECRET}`).digest('hex');

export async function createCustomerSession(id: string) {
  const token = await new SignJWT({ typ: 'customer' }).setProtectedHeader({ alg: 'HS256' })
    .setSubject(id).setIssuedAt().setExpirationTime('30d').sign(secret());
  (await cookies()).set(COOKIE, token, { httpOnly: true, secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax', path: '/', maxAge: 60 * 60 * 24 * 30 });
}
export async function getCustomer() {
  const token = (await cookies()).get(COOKIE)?.value;
  if (!token) return null;
  try {
    const { payload } = await jwtVerify(token, secret());
    if (payload.typ !== 'customer' || !payload.sub) return null;
    return await prisma.customer.findUnique({ where: { id: String(payload.sub) } });
  } catch { return null; }
}
export async function clearCustomerSession() { (await cookies()).delete(COOKIE); }
