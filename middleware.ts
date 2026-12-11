import { NextResponse, type NextRequest } from 'next/server';
import { jwtVerify } from 'jose';

const secret = new TextEncoder().encode(process.env.AUTH_SECRET || 'dev-only-secret-change-me-before-deploy');

export async function middleware(req: NextRequest) {
  const { pathname } = req.nextUrl;
  if (pathname.endsWith('/login')) return NextResponse.next();

  const portal = pathname.startsWith('/super') ? 'super' : 'admin';
  const token = req.cookies.get('xv_staff')?.value;
  try {
    if (!token) throw new Error('no token');
    await jwtVerify(token, secret);
    return NextResponse.next();
  } catch {
    const url = req.nextUrl.clone();
    url.pathname = `/${portal}/login`;
    url.search = '';
    return NextResponse.redirect(url);
  }
}

export const config = { matcher: ['/admin/:path*', '/super/:path*'] };
