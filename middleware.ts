import { NextResponse, type NextRequest } from 'next/server';
import { jwtVerify } from 'jose';

function getAuthSecret() {
  const value = process.env.AUTH_SECRET;
  if (!value || value.length < 32) throw new Error('AUTH_SECRET must be configured with at least 32 characters');
  return new TextEncoder().encode(value);
}

export async function middleware(req: NextRequest) {
  const { pathname } = req.nextUrl;
  if (pathname.endsWith('/login')) return NextResponse.next();

  const portal = pathname.startsWith('/superdomain') || pathname.startsWith('/super') ? 'super' : 'admin';
  const token = req.cookies.get('xv_staff')?.value;
  try {
    if (!token) throw new Error('no token');
    await jwtVerify(token, getAuthSecret());
    return NextResponse.next();
  } catch {
    const url = req.nextUrl.clone();
    url.pathname = portal === 'super' ? '/superdomain/login' : '/admin/login';
    url.search = '';
    return NextResponse.redirect(url);
  }
}

export const config = { matcher: ['/admin/:path*', '/super/:path*', '/superdomain/:path*'] };
