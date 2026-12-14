import { NextResponse, type NextRequest } from 'next/server';
import { SignJWT, jwtVerify } from 'jose';

const STAFF_COOKIE = process.env.NODE_ENV === 'production' ? '__Host-xv_staff' : 'xv_staff';

function getAuthSecret() {
  const value = process.env.AUTH_SECRET;
  if (!value || value.length < 32) throw new Error('AUTH_SECRET must be configured with at least 32 characters');
  return new TextEncoder().encode(value);
}

export async function middleware(req: NextRequest) {
  const { pathname } = req.nextUrl;
  if (pathname.endsWith('/login')) return NextResponse.next();

  const portal = pathname.startsWith('/superdomain') || pathname.startsWith('/super') ? 'super' : 'admin';
  const token = req.cookies.get(STAFF_COOKIE)?.value;
  try {
    if (!token) throw new Error('no token');
    const { payload } = await jwtVerify(token, getAuthSecret(), {
      algorithms: ['HS256'],
      issuer: 'xevrona',
      audience: 'xevrona-staff',
    });
    if (!payload.sub || typeof payload.ver !== 'number' || !Number.isInteger(payload.ver) || typeof payload.authAt !== 'number') throw new Error('invalid staff session');
    if (Math.floor(Date.now() / 1000) - payload.authAt > 12 * 60 * 60) throw new Error('absolute staff session lifetime exceeded');
    if (portal === 'super' && payload.role !== 'SUPER_ADMIN') {
      const url = req.nextUrl.clone();
      url.pathname = '/admin';
      url.search = '';
      return NextResponse.redirect(url);
    }
    const refreshed = await new SignJWT({ role: payload.role, ver: payload.ver, authAt: payload.authAt })
      .setProtectedHeader({ alg: 'HS256' })
      .setIssuer('xevrona')
      .setAudience('xevrona-staff')
      .setSubject(String(payload.sub))
      .setIssuedAt()
      .setExpirationTime('30m')
      .sign(getAuthSecret());
    const response = NextResponse.next();
    response.cookies.set(STAFF_COOKIE, refreshed, {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: 60 * 30,
    });
    return response;
  } catch {
    const url = req.nextUrl.clone();
    url.pathname = portal === 'super' ? '/superdomain/login' : '/admin/login';
    url.search = '';
    return NextResponse.redirect(url);
  }
}

export const config = { matcher: ['/admin/:path*', '/super/:path*', '/superdomain/:path*'] };
