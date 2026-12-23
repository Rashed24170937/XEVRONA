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

  if (hostname === `www.${CANONICAL_HOST}` || hostname === CANONICAL_HOST && req.nextUrl.protocol !== 'https:') {
    const url = req.nextUrl.clone();
    url.hostname = CANONICAL_HOST;
    url.protocol = 'https:';
    return NextResponse.redirect(url, 308);
  }

  const { pathname } = req.nextUrl;
  const isSuperPortal = pathname.startsWith('/superadmin') || pathname.startsWith('/super');
  const isAdminPortal = pathname.startsWith('/admin');
  if (!isSuperPortal && !isAdminPortal) return NextResponse.next();

  // Canonical portal roots render their own login form when signed out.
  // Nested protected pages continue to use the dedicated login aliases.
  const isPortalRoot = pathname === '/admin' || pathname === '/superadmin';
  const token = req.cookies.get('xv_staff')?.value;
  try {
    if (!token) {
      if (isPortalRoot) return NextResponse.next();
      throw new Error('no token');
    }
    const { payload } = await jwtVerify(token, getAuthSecret());

    // The two browser control panels are mutually exclusive.
    if (!pathname.startsWith('/api/')) {
      if (isAdminPortal && payload.role === 'SUPER_ADMIN') {
        const url = req.nextUrl.clone();
        url.pathname = '/superadmin';
        url.search = '';
        return NextResponse.redirect(url);
      }
      if (isSuperPortal && payload.role !== 'SUPER_ADMIN') {
        const url = req.nextUrl.clone();
        url.pathname = '/admin';
        url.search = '';
        return NextResponse.redirect(url);
      }
    }
    return NextResponse.next();
  } catch {
    if (isPortalRoot) return NextResponse.next();
    const url = req.nextUrl.clone();
    url.pathname = isSuperPortal ? '/superadmin' : '/admin';
    url.search = '';
    return NextResponse.redirect(url);
  }
}

export const config = { matcher: ['/:path*'] };
