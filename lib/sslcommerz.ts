import { request as httpsRequest } from 'node:https';
import { siteUrl } from './format';

const base = () =>
  process.env.SSLCZ_LIVE === 'true' ? 'https://securepay.sslcommerz.com' : 'https://sandbox.sslcommerz.com';

export const sslConfigured = () => Boolean(process.env.SSLCZ_STORE_ID && process.env.SSLCZ_STORE_PASSWORD);

type InitInput = {
  number: string;
  total: number;
  name: string;
  phone: string;
  email?: string | null;
  address: string;
  district: string;
  itemCount: number;
};

export async function initSslPayment(o: InitInput) {
  const site = siteUrl();
  const body = new URLSearchParams({
    store_id: process.env.SSLCZ_STORE_ID!,
    store_passwd: process.env.SSLCZ_STORE_PASSWORD!,
    total_amount: String(o.total),
    currency: 'BDT',
    tran_id: o.number,
    success_url: `${site}/api/payment/success`,
    fail_url: `${site}/api/payment/fail`,
    cancel_url: `${site}/api/payment/cancel`,
    ipn_url: `${site}/api/payment/ipn`,
    cus_name: o.name,
    cus_email: o.email || 'noreply@xevrona.shop',
    cus_add1: o.address,
    cus_city: o.district,
    cus_country: 'Bangladesh',
    cus_phone: o.phone,
    shipping_method: 'NO',
    product_name: `XEVRONA Order ${o.number}`,
    product_category: 'general',
    product_profile: 'general',
    num_of_item: String(o.itemCount),
  });
  const data = await new Promise<Record<string, unknown>>((resolve, reject) => {
    const req = httpsRequest(
      `${base()}/gwprocess/v4/api.php`,
      {
        method: 'POST',
        headers: {
          'content-type': 'application/x-www-form-urlencoded',
          'content-length': Buffer.byteLength(body.toString()),
        },
      },
      (res) => {
        let raw = '';
        res.setEncoding('utf8');
        res.on('data', (chunk: string) => { raw += chunk; });
        res.on('end', () => {
          if (!res.statusCode || res.statusCode < 200 || res.statusCode >= 300) {
            reject(new Error(`SSLCommerz returned HTTP ${res.statusCode || 'unknown'}`));
            return;
          }
          try {
            resolve(JSON.parse(raw) as Record<string, unknown>);
          } catch {
            reject(new Error('SSLCommerz returned an invalid response'));
          }
        });
      },
    );
    const timeout = setTimeout(() => {
      req.destroy(new Error('SSLCommerz connection timed out after 30 seconds'));
    }, 30_000);
    req.on('close', () => clearTimeout(timeout));
    req.on('error', (error) => reject(error));
    req.end(body.toString());
  });
  if (data.status !== 'SUCCESS' || typeof data.GatewayPageURL !== 'string' || !data.GatewayPageURL) {
    const reason = typeof data.failedreason === 'string' && data.failedreason
      ? data.failedreason
      : 'Could not start the payment gateway';
    throw new Error(reason);
  }
  return data.GatewayPageURL;
}

export async function validateSslPayment(valId: string) {
  const url = new URL(`${base()}/validator/api/validationserverAPI.php`);
  url.searchParams.set('val_id', valId);
  url.searchParams.set('store_id', process.env.SSLCZ_STORE_ID!);
  url.searchParams.set('store_passwd', process.env.SSLCZ_STORE_PASSWORD!);
  url.searchParams.set('format', 'json');
  const res = await fetch(url, { cache: 'no-store' });
  return (await res.json()) as Record<string, string>;
}
