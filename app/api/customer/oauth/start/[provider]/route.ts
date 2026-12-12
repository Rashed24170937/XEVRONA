import crypto from 'crypto';
import { NextResponse, type NextRequest } from 'next/server';

export async function GET(req: NextRequest, { params }: { params: Promise<{ provider: string }> }) {
  const { provider } = await params;
  if (provider !== 'google' && provider !== 'facebook') return NextResponse.json({ error: 'Unsupported provider' }, { status: 404 });
  const clientId = provider === 'google' ? process.env.GOOGLE_CLIENT_ID : process.env.FACEBOOK_APP_ID;
  if (!clientId) return NextResponse.redirect(new URL('/login?error=provider-not-configured', req.url));
  const state = crypto.randomBytes(32).toString('hex');
  const base = process.env.NEXT_PUBLIC_SITE_URL || req.nextUrl.origin;
  const callback = `${base}/api/customer/oauth/callback/${provider}`;
  const url = provider === 'google'
    ? new URL('https://accounts.google.com/o/oauth2/v2/auth')
    : new URL('https://www.facebook.com/v22.0/dialog/oauth');
  url.searchParams.set('client_id', clientId);
  url.searchParams.set('redirect_uri', callback);
  url.searchParams.set('response_type', 'code');
  url.searchParams.set('state', state);
  if (provider === 'google') { url.searchParams.set('scope', 'openid email profile'); url.searchParams.set('prompt', 'select_account'); }
  else { url.searchParams.set('scope', 'email,public_profile'); }
  const res = NextResponse.redirect(url);
  res.cookies.set(`xv_oauth_${provider}`, state, { httpOnly: true, secure: process.env.NODE_ENV === 'production', sameSite: 'lax', path: '/', maxAge: 600 });
  return res;
}
