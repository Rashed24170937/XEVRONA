import test from 'node:test';
import assert from 'node:assert/strict';
import { checkoutSchema } from '../lib/checkout-schema';

const validCheckout = {
  acceptedTerms: true,
  items: [{ id: 'product-test-id', qty: 1 }],
  name: 'Test Customer',
  phone: '01712345678',
  email: '',
  address: 'House 10, Road 2, Dhaka',
  district: 'Dhaka',
  area: 'INSIDE_DHAKA' as const,
  paymentMethod: 'COD' as const,
};

test('rejects checkout when Terms acceptance is missing', () => {
  const { acceptedTerms: _acceptedTerms, ...withoutTerms } = validCheckout;
  const result = checkoutSchema.safeParse(withoutTerms);
  assert.equal(result.success, false);
  if (!result.success) assert.match(result.error.issues[0].message, /accept the Terms/i);
});

test('rejects checkout when Terms acceptance is false', () => {
  const result = checkoutSchema.safeParse({ ...validCheckout, acceptedTerms: false });
  assert.equal(result.success, false);
});

test('accepts valid checkout data when Terms are accepted', () => {
  const result = checkoutSchema.safeParse(validCheckout);
  assert.equal(result.success, true);
});

test('rejects invalid quantities before order creation', () => {
  const result = checkoutSchema.safeParse({
    ...validCheckout,
    items: [{ id: 'product-test-id', qty: 0 }],
  });
  assert.equal(result.success, false);
});
