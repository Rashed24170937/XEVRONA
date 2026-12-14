import crypto from 'crypto';
import { SignJWT, jwtVerify } from 'jose';
import { cookies } from 'next/headers';
import { prisma } from './prisma';

const COOKIE = process.env.NODE_ENV === 'production' ? '__Host-xv_customer' : 'xv_customer';
export const CUSTOMER_SECOND_FACTOR_COOKIE = process.env.NODE_ENV === 'production' ? '__Host-xv_customer_2fa' : 'xv_customer_2fa';
const secret = () => {
  const v = process.env.AUTH_SECRET;
  if (!v || v.length < 32) throw new Error('AUTH_SECRET is not configured');
  return new TextEncoder().encode(v);
};
export const normalizeEmail = (v: string) => v.trim().toLowerCase();
export const customerCodeHash = (email: string, code: string) =>
  crypto.createHash('sha256').update(`${email}:${code}:${process.env.AUTH_SECRET}`).digest('hex');

export async function createCustomerSession(id: string) {
  const customer = await prisma.customer.findUnique({ where: { id }, select: { sessionVersion: true } });
  if (!customer) throw new Error('Customer account not found');
  const token = await new SignJWT({ typ: 'customer', ver: customer.sessionVersion }).setProtectedHeader({ alg: 'HS256' })
    .setIssuer('xevrona').setAudience('xevrona-customer').setSubject(id).setIssuedAt().setExpirationTime('30d').sign(secret());
  const jar = await cookies();
  jar.delete(CUSTOMER_SECOND_FACTOR_COOKIE);
  jar.set(COOKIE, token, { httpOnly: true, secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax', path: '/', maxAge: 60 * 60 * 24 * 30 });
}
export async function getCustomer() {
  const token = (await cookies()).get(COOKIE)?.value;
  if (!token) return null;
  try {
    const { payload } = await jwtVerify(token, secret(), { algorithms: ['HS256'], issuer: 'xevrona', audience: 'xevrona-customer' });
    if (payload.typ !== 'customer' || !payload.sub || typeof payload.ver !== 'number') return null;
    const customer = await prisma.customer.findUnique({ where: { id: String(payload.sub) } });
    return customer && customer.sessionVersion === payload.ver ? customer : null;
  } catch { return null; }
}
export async function createCustomerSecondFactorChallenge(id: string) {
  return new SignJWT({ typ: 'customer-2fa' }).setProtectedHeader({ alg: 'HS256' })
    .setIssuer('xevrona').setAudience('xevrona-customer-2fa').setSubject(id).setIssuedAt().setExpirationTime('5m').sign(secret());
}

export async function verifyCustomerSecondFactorChallenge(token: string | undefined, id: string) {
  if (!token) return false;
  try {
    const { payload } = await jwtVerify(token, secret(), { algorithms: ['HS256'], issuer: 'xevrona', audience: 'xevrona-customer-2fa' });
    return payload.typ === 'customer-2fa' && payload.sub === id;
  } catch { return false; }
}

export async function clearCustomerSession() { const jar = await cookies(); jar.delete(COOKIE); jar.delete(CUSTOMER_SECOND_FACTOR_COOKIE); }
