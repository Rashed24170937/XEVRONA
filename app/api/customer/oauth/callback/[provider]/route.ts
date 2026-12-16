import { NextRequest, NextResponse } from 'next/server';
import crypto from 'crypto';
import { createCustomerChallenge, createCustomerSession, getCustomer, customerCodeHash } from '@/lib/customer-auth';
import { prisma } from '@/lib/prisma';
import { mailLayout, sendMail } from '@/lib/mail';


const sha256 = (value: string) => crypto.createHash('sha256').update(value).digest('hex');

async function mobileTicketRedirect(input: {
  customerId: string;
  provider: string;
  appState: string;
  codeChallenge: string;
  accountCreated: boolean;
  secondFactorRequired?: boolean;
}) {
  const ticket = crypto.randomBytes(32).toString('base64url');
  await prisma.mobileOAuthTicket.create({
    data: {
      ticketHash: sha256(ticket),
      customerId: input.customerId,
      provider: input.provider,
      appStateHash: sha256(input.appState),
      codeChallenge: input.codeChallenge,
      accountCreated: input.accountCreated,
      secondFactorRequired: input.secondFactorRequired ?? false,
      expiresAt: new Date(Date.now() + 2 * 60 * 1000),
    },
  });
  const res = NextResponse.redirect(
    `xevrona://oauth/callback?ticket=${encodeURIComponent(ticket)}&state=${encodeURIComponent(input.appState)}`,
  );
  for (const name of ['xv_oauth_google', 'xv_oauth_facebook', 'xv_oauth_mobile_google', 'xv_oauth_mobile_facebook', 'xv_oauth_app_state_google', 'xv_oauth_app_state_facebook', 'xv_oauth_pkce_google', 'xv_oauth_pkce_facebook', 'xv_oauth_link_google', 'xv_oauth_link_facebook']) {
    res.cookies.delete(name);
  }
  return res;
}

export async function GET(req: NextRequest, { params }: { params: Promise<{ provider: string }> }) {
  const { provider } = await params;
  // Always redirect customers to the public site URL, never Render's internal localhost origin.
  const baseRaw = process.env.NEXT_PUBLIC_SITE_URL || req.nextUrl.origin;
  const base = baseRaw.endsWith('/') ? baseRaw.slice(0, -1) : baseRaw;
  const appUrl = (path: string) => new URL(path, `${base}/`);
  const mobile = provider === 'google' || provider === 'facebook'
    ? req.cookies.get(`xv_oauth_mobile_${provider}`)?.value === '1'
    : false;
  const appState = provider === 'google' || provider === 'facebook'
    ? req.cookies.get(`xv_oauth_app_state_${provider}`)?.value || ''
    : '';
  const codeChallenge = provider === 'google' || provider === 'facebook'
    ? req.cookies.get(`xv_oauth_pkce_${provider}`)?.value || ''
    : '';
  const validMobileContext = mobile && /^[A-Za-z0-9_-]{32,128}$/.test(appState)
    && /^[A-Za-z0-9_-]{43}$/.test(codeChallenge);
  const fail = (reason: string) => {
    if (validMobileContext) {
      const response = NextResponse.redirect(
        `xevrona://oauth/callback?error=${encodeURIComponent(reason)}&state=${encodeURIComponent(appState)}`,
      );
      for (const name of ['xv_oauth_google', 'xv_oauth_facebook', 'xv_oauth_mobile_google', 'xv_oauth_mobile_facebook', 'xv_oauth_app_state_google', 'xv_oauth_app_state_facebook', 'xv_oauth_pkce_google', 'xv_oauth_pkce_facebook', 'xv_oauth_link_google', 'xv_oauth_link_facebook']) {
        response.cookies.delete(name);
      }
      return response;
    }
    return NextResponse.redirect(appUrl(`/login?error=${encodeURIComponent(reason)}`));
  };
  if (provider !== 'google' && provider !== 'facebook') return fail('oauth-failed');
  const expected = req.cookies.get(`xv_oauth_${provider}`)?.value;
  const state = req.nextUrl.searchParams.get('state');
  const code = req.nextUrl.searchParams.get('code');
  const providerError = req.nextUrl.searchParams.get('error');
  if (providerError) return fail(providerError === 'access_denied' ? 'oauth-cancelled' : 'oauth-failed');
  if (!expected || !state || state !== expected || !code) return fail('oauth-state');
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
    const linkToken = req.cookies.get(`xv_oauth_link_${provider}`)?.value;
    if (linkToken) {
      if (!mobile || !validMobileContext) return fail('link-expired');
      const intent = await prisma.mobileOAuthLinkIntent.findUnique({
        where: { tokenHash: sha256(linkToken) },
      });
      if (!intent || intent.provider !== provider || intent.usedAt || intent.expiresAt <= new Date()) return fail('link-expired');
      const existingProviderAccount = await prisma.customer.findFirst({
        where: provider === 'google' ? { googleId: providerId } : { facebookId: providerId },
        select: { id: true },
      });
      if (existingProviderAccount && existingProviderAccount.id !== intent.customerId) return fail('provider-already-linked');
      const target = await prisma.customer.findUnique({
        where: { id: intent.customerId },
        select: { id: true, googleId: true, facebookId: true, image: true, phone: true },
      });
      if (!target) return fail('link-expired');
      const currentProviderId = provider === 'google' ? target.googleId : target.facebookId;
      if (currentProviderId && currentProviderId !== providerId) return fail('provider-already-linked');
      await prisma.$transaction(async (tx) => {
        const consumed = await tx.mobileOAuthLinkIntent.updateMany({
          where: { id: intent.id, usedAt: null, expiresAt: { gt: new Date() } },
          data: { usedAt: new Date() },
        });
        if (consumed.count !== 1) throw new Error('OAUTH_LINK_INTENT_ALREADY_USED');
        await tx.customer.update({
          where: { id: target.id },
          data: {
            ...(provider === 'google' ? { googleId: providerId } : { facebookId: providerId }),
            image: target.image || image,
          },
        });
        await tx.customerAccountLog.create({
          data: {
            customerId: target.id,
            event: 'OAUTH_ACCOUNT_LINKED',
            detail: provider === 'google' ? 'Google account linked to existing customer account' : 'Facebook account linked to existing customer account',
            phone: target.phone,
          },
        });
      });
      const linked = NextResponse.redirect(
        `xevrona://oauth/callback?linked=${provider}&state=${encodeURIComponent(appState)}`,
      );
      for (const name of ['xv_oauth_google', 'xv_oauth_facebook', 'xv_oauth_mobile_google', 'xv_oauth_mobile_facebook', 'xv_oauth_app_state_google', 'xv_oauth_app_state_facebook', 'xv_oauth_pkce_google', 'xv_oauth_pkce_facebook', 'xv_oauth_link_google', 'xv_oauth_link_facebook']) linked.cookies.delete(name);
      return linked;
    }
    const where = provider === 'google' ? { googleId: providerId } : { facebookId: providerId };
    let customer = await prisma.customer.findFirst({ where });
    let accountCreated = false;
    if (!customer) {
      const existing = await prisma.customer.findUnique({ where: { email } });
      if (existing) {
        const signedIn = await getCustomer();
        if (!signedIn || signedIn.id !== existing.id) return fail('account-link-required');
        customer = await prisma.customer.update({ where: { id: existing.id }, data: { ...(provider === 'google' ? { googleId: providerId } : { facebookId: providerId }), image: image || existing.image } });
      } else {
        customer = await prisma.customer.create({ data: { email, name, image, ...(provider === 'google' ? { googleId: providerId } : { facebookId: providerId }) } });
        accountCreated = true;
      }
    }
    if (customer.twoFactorEnabled) {
      const recent = await prisma.customerOtpCode.count({ where: { email, createdAt: { gt: new Date(Date.now() - 10 * 60 * 1000) } } });
      if (recent >= 3) return fail('too-many-codes');
      const code = String(crypto.randomInt(100000, 1000000));
      await prisma.customerOtpCode.updateMany({ where: { email, used: false }, data: { used: true } });
      await prisma.customerOtpCode.create({ data: { email, codeHash: customerCodeHash(email, code), expiresAt: new Date(Date.now() + 5 * 60 * 1000) } });
      try {
        await sendMail({ to: email, subject: 'Your XEVRONA second-step verification code',
          html: mailLayout('Additional sign-in verification', `<p>Enter this second code to finish signing in:</p><p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block">${code}</p><p>This code expires in 5 minutes. Do not share it.</p>`) });
      } catch (e) {
        await prisma.customerOtpCode.updateMany({ where: { email, codeHash: customerCodeHash(email, code) }, data: { used: true } });
        console.error('OAuth 2FA email failed', e);
        return fail('verification-email-failed');
      }
      if (mobile) {
        return mobileTicketRedirect({ customerId: customer.id, provider, appState, codeChallenge, accountCreated, secondFactorRequired: true });
      }
      const res = NextResponse.redirect(appUrl(`/login?step=second&email=${encodeURIComponent(email)}`));
      res.cookies.set('xv_customer_2fa', await createCustomerChallenge(customer.id), { httpOnly: true, secure: process.env.NODE_ENV === 'production', sameSite: 'lax', path: '/', maxAge: 300 });
      res.cookies.delete(`xv_oauth_${provider}`);
      return res;
    }
    if (mobile) {
      return mobileTicketRedirect({ customerId: customer.id, provider, appState, codeChallenge, accountCreated });
    }
    await createCustomerSession(customer.id);
    await prisma.customerAccountLog.create({
      data: {
        customerId: customer.id,
        event: accountCreated ? 'ACCOUNT_CREATED' : 'SIGN_IN',
        detail: accountCreated
          ? 'Customer account created and activated with verified OAuth'
          : provider === 'google' ? 'Google sign-in' : 'Facebook sign-in',
        phone: customer.phone,
      },
    });
    const res = NextResponse.redirect(appUrl('/account'));
    res.cookies.delete(`xv_oauth_${provider}`);
    return res;
  } catch (e) {
    console.error('Customer OAuth callback failed', e);
    return fail('oauth-failed');
  }
}
