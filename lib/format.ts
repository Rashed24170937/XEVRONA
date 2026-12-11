export const taka = (n: number) => '৳' + Math.round(n).toLocaleString('en-IN');

export const fmtDate = (d: Date | string) =>
  new Date(d).toLocaleString('bn-BD', { dateStyle: 'medium', timeStyle: 'short', timeZone: 'Asia/Dhaka' });

export const dayKey = (d: Date) => d.toLocaleDateString('en-CA', { timeZone: 'Asia/Dhaka' });

export const siteUrl = () => (process.env.NEXT_PUBLIC_SITE_URL || 'http://localhost:3000').replace(/\/$/, '');

export const STATUS_LABEL: Record<string, string> = {
  PENDING: 'New order',
  CONFIRMED: 'Confirmed',
  PROCESSING: 'Processing',
  SHIPPED: 'Shipped',
  DELIVERED: 'Delivered',
  CANCELLED: 'Cancelled',
  RETURNED: 'Returned',
};

export const PAY_STATUS_LABEL: Record<string, string> = {
  UNPAID: 'Unpaid',
  PAID: 'Paid',
  FAILED: 'Failed',
  REFUNDED: 'Refunded',
};

export const METHOD_LABEL: Record<string, string> = {
  COD: 'Cash on Delivery',
  SSLCOMMERZ: 'Online Payment',
  BKASH: 'bKash',
  NAGAD: 'Nagad',
};

export const STATUS_TONE: Record<string, string> = {
  PENDING: 'warn',
  CONFIRMED: 'info',
  PROCESSING: 'info',
  SHIPPED: 'info',
  DELIVERED: 'ok',
  CANCELLED: 'bad',
  RETURNED: 'bad',
  UNPAID: 'warn',
  PAID: 'ok',
  FAILED: 'bad',
  REFUNDED: 'muted',
};

export function slugify(text: string) {
  const s = text
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 60);
  return s || 'item';
}

export const shortId = (len = 4) => Math.random().toString(36).slice(2, 2 + len);

// 01XXXXXXXXX format - returns null if invalid
export function normalizePhone(input: string) {
  const digits = input.replace(/[\s-]/g, '').replace(/^\+?88/, '');
  return /^01[3-9]\d{8}$/.test(digits) ? digits : null;
}
