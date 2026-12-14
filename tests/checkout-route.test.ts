import test from 'node:test';
import assert from 'node:assert/strict';
import { POST } from '../app/api/checkout/route';

process.env.NEXT_PUBLIC_SITE_URL = 'http://localhost:3000';

const validCheckout = {
  acceptedTerms: true,
  items: [{ id: 'product-test-id', qty: 1 }],
  name: 'Test Customer',
  phone: '01712345678',
  email: '',
  address: 'House 10, Road 2, Dhaka',
  district: 'Dhaka',
  area: 'INSIDE_DHAKA',
  paymentMethod: 'COD',
};

function request(body: unknown) {
  return new Request('http://localhost/api/checkout', {
    method: 'POST',
    headers: { 'content-type': 'application/json', origin: 'http://localhost:3000' },
    body: JSON.stringify(body),
  });
}

test('checkout API rejects requests without Terms acceptance', async () => {
  const { acceptedTerms: _acceptedTerms, ...withoutTerms } = validCheckout;
  const response = await POST(request(withoutTerms));
  assert.equal(response.status, 400);
  const body = await response.json();
  assert.match(body.error, /accept the Terms/i);
});

test('checkout API rejects requests with Terms acceptance set to false', async () => {
  const response = await POST(request({ ...validCheckout, acceptedTerms: false }));
  assert.equal(response.status, 400);
});

test('checkout API rejects malformed JSON without creating an order', async () => {
  const response = await POST(new Request('http://localhost/api/checkout', {
    method: 'POST',
    headers: { 'content-type': 'application/json', origin: 'http://localhost:3000' },
    body: '{invalid-json',
  }));
  assert.equal(response.status, 400);
});
