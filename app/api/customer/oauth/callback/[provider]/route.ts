import { NextRequest, NextResponse } from 'next/server';
import { createCustomerSession, getCustomer } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';

export async function GET(req: NextRequest, { params }: { params: Promise<{ provider: string }> }) {
  const { provider } = await params;
  const fail = (reason: string) => NextResponse.redirect(new URL(`/login?error=${reason}`, req.url));
  if (provider !== 'google' && provider !== 'facebook') return fail('oauth-failed');
  const expected = req.cookies.get(`xv_oauth_${provider}`)?.value;
  const state = req.nextUrl.searchParams.get('state');
  const code = req.nextUrl.searchParams.get('code');
  if (!expected || !state || state !== expected || !code) return fail('oauth-state');
  const base = process.env.NEXT_PUBLIC_SITE_URL || req.nextUrl.origin;
  const redirectUri = `${base}/api/customer/oauth/callback/${provider}`;
  try {
    let email = '', name = '', image: string | null = null, providerId = '';
    if (provider === 'google') {
      const clientId = process.env.GOOGLE_CLIENT_ID, clientSecret = process.env.GOOGLE_CLIENT_SECRET;
      if (!clientId || !clientSecret) return fail('provider-not-configured');
      const tokenRes = await fetch('https://oauth2.googleapis.com/token', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({ code, client_id: clientId, client_secret: clientSecret, redirect_uri: redirectUri, grant_type: 'authorization_code' }) });
      if (!tokenRes.ok) return fail('oauth-failed');
      const token = await tokenRes.json();
      const profileRes = await fetch('https://openidconnect.googleapis.com/v1/userinfo', { headers: { Authorization: `Bearer ${token.access_token}` } });
      if (!profileRes.ok) return fail('oauth-failed');
      const p = await profileRes.json();
      if (p.email_verified !== true || !p.email || !p.sub) return fail('email-unverified');
      email = String(p.email).toLowerCase(); name = String(p.name || email.split('@')[0]); image = p.picture || null; providerId = String(p.sub);
    } else {
      const clientId = process.env.FACEBOOK_APP_ID, clientSecret = process.env.FACEBOOK_APP_SECRET;
      if (!clientId || !clientSecret) return fail('provider-not-configured');
      const tokenUrl = new URL('https://graph.facebook.com/v22.0/oauth/access_token');
      tokenUrl.search = new URLSearchParams({ client_id: clientId, client_secret: clientSecret, redirect_uri: redirectUri, code }).toString();
      const tokenRes = await fetch(tokenUrl);
      if (!tokenRes.ok) return fail('oauth-failed');
      const token = await tokenRes.json();
      const profileUrl = new URL('https://graph.facebook.com/me');
      profileUrl.search = new URLSearchParams({ fields: 'id,name,email,picture', access_token: token.access_token }).toString();
      const profileRes = await fetch(profileUrl);
      if (!profileRes.ok) return fail('oauth-failed');
      const p = await profileRes.json();
      if (!p.email || !p.id) return fail('facebook-email-required');
      email = String(p.email).toLowerCase(); name = String(p.name || email.split('@')[0]); image = p.picture?.data?.url || null; providerId = String(p.id);
    }
    const where = provider === 'google' ? { googleId: providerId } : { facebookId: providerId };
    let customer = await prisma.customer.findFirst({ where });
    if (!customer) {
      const existing = await prisma.customer.findUnique({ where: { email } });
      if (existing) {
        const signedIn = await getCustomer();
        if (!signedIn || signedIn.id !== existing.id) return fail('account-link-required');
        customer = await prisma.customer.update({ where: { id: existing.id }, data: { ...(provider === 'google' ? { googleId: providerId } : { facebookId: providerId }), image: image || existing.image } });
      } else {
        customer = await prisma.customer.create({ data: { email, name, image, ...(provider === 'google' ? { googleId: providerId } : { facebookId: providerId }) } });
      }
    }
    await createCustomerSession(customer.id);
    const res = NextResponse.redirect(new URL('/account', req.url));
    res.cookies.delete(`xv_oauth_${provider}`);
    return res;
  } catch (e) {
    console.error('Customer OAuth callback failed', e);
    return fail('oauth-failed');
  }
}
