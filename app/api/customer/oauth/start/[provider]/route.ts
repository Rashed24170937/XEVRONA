import crypto from 'crypto';
import { NextResponse, type NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';

const APP_STATE_PATTERN = /^[A-Za-z0-9_-]{32,128}$/;
const PKCE_PATTERN = /^[A-Za-z0-9_-]{43}$/;
const sha256 = (value: string) => crypto.createHash('sha256').update(value).digest('hex');

export async function GET(req: NextRequest, { params }: { params: Promise<{ provider: string }> }) {
  const { provider } = await params;
  if (provider !== 'google' && provider !== 'facebook') return NextResponse.json({ error: 'Unsupported provider' }, { status: 404 });
  const mobile = req.nextUrl.searchParams.get('mobile') === '1';
  const appState = req.nextUrl.searchParams.get('app_state') || '';
  const codeChallenge = req.nextUrl.searchParams.get('code_challenge') || '';
  const linkToken = req.nextUrl.searchParams.get('link_token') || '';
  if (mobile && (!APP_STATE_PATTERN.test(appState) || !PKCE_PATTERN.test(codeChallenge))) {
    return NextResponse.json({ error: 'Invalid mobile OAuth parameters' }, { status: 400 });
  }
  if (linkToken && (!mobile || !/^[A-Za-z0-9_-]{40,64}$/.test(linkToken))) {
    return NextResponse.json({ error: 'Invalid account-link request.' }, { status: 400 });
  }

  let linkIntent: { id: string; provider: string; expiresAt: Date; usedAt: Date | null } | null = null;
  if (linkToken) {
    linkIntent = await prisma.mobileOAuthLinkIntent.findUnique({
      where: { tokenHash: sha256(linkToken) },
      select: { id: true, provider: true, expiresAt: true, usedAt: true },
    });
    if (!linkIntent || linkIntent.provider !== provider || linkIntent.usedAt || linkIntent.expiresAt <= new Date()) {
      return NextResponse.redirect(`xevrona://oauth/callback?error=link-expired&state=${encodeURIComponent(appState)}`);
    }
  }

  const clientId = provider === 'google' ? process.env.GOOGLE_CLIENT_ID : process.env.FACEBOOK_APP_ID;
  if (!clientId) {
    if (mobile) {
      return NextResponse.redirect(
        `xevrona://oauth/callback?error=provider-not-configured&state=${encodeURIComponent(appState)}`,
      );
    }
    return NextResponse.redirect(new URL('/login?error=provider-not-configured', req.url));
  }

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
  const cookieOptions = { httpOnly: true, secure: process.env.NODE_ENV === 'production', sameSite: 'lax' as const, path: '/', maxAge: 600 };
  res.cookies.set(`xv_oauth_${provider}`, state, cookieOptions);
  res.cookies.set(`xv_oauth_mobile_${provider}`, mobile ? '1' : '0', cookieOptions);
  if (mobile) {
    res.cookies.set(`xv_oauth_app_state_${provider}`, appState, cookieOptions);
    res.cookies.set(`xv_oauth_pkce_${provider}`, codeChallenge, cookieOptions);
  }
  if (linkToken) res.cookies.set(`xv_oauth_link_${provider}`, linkToken, cookieOptions);
  else res.cookies.delete(`xv_oauth_link_${provider}`);
  return res;
}
