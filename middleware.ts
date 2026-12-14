import { NextResponse, type NextRequest } from 'next/server';
import { jwtVerify } from 'jose';

const CANONICAL_HOST = 'xevrona.shop';

function getAuthSecret() {
  const value = process.env.AUTH_SECRET;
  if (!value || value.length < 32) throw new Error('AUTH_SECRET must be configured with at least 32 characters');
  return new TextEncoder().encode(value);
}

export async function middleware(req: NextRequest) {
  const hostname = req.nextUrl.hostname.toLowerCase();

  // Keep one public origin for SEO: HTTPS on the apex domain.
  if (hostname === `www.${CANONICAL_HOST}` || hostname === CANONICAL_HOST && req.nextUrl.protocol !== 'https:') {
    const url = req.nextUrl.clone();
    url.hostname = CANONICAL_HOST;
    url.protocol = 'https:';
    return NextResponse.redirect(url, 308);
  }

  const { pathname } = req.nextUrl;
  const isSuperPortal = pathname.startsWith('/superdomain') || pathname.startsWith('/super');
  const isAdminPortal = pathname.startsWith('/admin');

  // Public storefront routes must not pass through staff authentication.
  if (!isSuperPortal && !isAdminPortal) return NextResponse.next();
  if (pathname.endsWith('/login')) return NextResponse.next();

  const portal = isSuperPortal ? 'super' : 'admin';
  const token = req.cookies.get('xv_staff')?.value;
  try {
    if (!token) throw new Error('no token');
    const { payload } = await jwtVerify(token, getAuthSecret());
    // Super Admin routes require an explicit SUPER_ADMIN role claim.
    // Legacy sessions without a role must sign in again to receive a role-bound token.
    if (portal === 'super' && payload.role !== 'SUPER_ADMIN') {
      const url = req.nextUrl.clone();
      url.pathname = '/admin';
      url.search = '';
      return NextResponse.redirect(url);
    }
    return NextResponse.next();
  } catch {
    const url = req.nextUrl.clone();
    url.pathname = portal === 'super' ? '/superdomain/login' : '/admin/login';
    url.search = '';
    return NextResponse.redirect(url);
  }
}

export const config = {
  matcher: ['/:path*'],
};
