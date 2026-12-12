'use client';

import { useState } from 'react';

type Product = { id: string; name: string; price: number; stock: number };
type Preview = {
  message: string; items: { name: string; qty: number; unitPrice: number; lineTotal: number }[];
  subtotal: number; shipping: number; total: number; currency: string;
  sideEffects: { orderCreated: boolean; stockChanged: boolean; paymentRequested: boolean; emailSent: boolean };
};

const money = (n: number) => new Intl.NumberFormat('en-BD', {
  style: 'currency', currency: 'BDT', maximumFractionDigits: 0,
}).format(n);

export function TestCheckoutForm({ products }: { products: Product[] }) {
  const [productId, setProductId] = useState(products[0]?.id || '');
  const [qty, setQty] = useState(1);
  const [name, setName] = useState('');
  const [phone, setPhone] = useState('');
  const [district, setDistrict] = useState('Dhaka');
  const [address, setAddress] = useState('Mirpur');
  const [paymentMethod, setPaymentMethod] = useState('COD');
  const [area, setArea] = useState('INSIDE_DHAKA');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [preview, setPreview] = useState<Preview | null>(null);

  async function runPreview(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setBusy(true); setError(''); setPreview(null);
    try {
      const response = await fetch('/api/checkout/test', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          acceptedTerms: true,
          items: [{ id: productId, qty }],
          name, phone, email: '', address, district, area, paymentMethod,
          note: 'ADMIN SAFE TEST PREVIEW',
        }),
      });
      const data = await response.json();
      if (!response.ok) throw new Error(data.error || 'Preview failed');
      setPreview(data);
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Preview failed');
    } finally { setBusy(false); }
  }

  return (
    <div className="panel" style={{ maxWidth: 760 }}>
      <p className="muted">This tool validates checkout data and calculates the total only. It never creates an order, reserves stock, contacts a payment gateway or sends email.</p>
      <form onSubmit={runPreview}>
        <label className="field-label">Product</label>
        <select className="field" value={productId} onChange={e => setProductId(e.target.value)} required>
          {products.map(p => <option key={p.id} value={p.id}>{p.name} — {money(p.price)} · Stock {p.stock}</option>)}
        </select>
        <label className="field-label">Quantity</label>
        <input className="field" type="number" min="1" max="20" value={qty} onChange={e => setQty(Number(e.target.value))} required />
        <label className="field-label">Customer name</label>
        <input className="field" value={name} onChange={e => setName(e.target.value)} minLength={2} maxLength={80} required />
        <label className="field-label">Mobile number</label>
        <input className="field" value={phone} onChange={e => setPhone(e.target.value)} placeholder="01XXXXXXXXX" required />
        <label className="field-label">District</label>
        <input className="field" value={district} onChange={e => setDistrict(e.target.value)} required />
        <label className="field-label">Full address</label>
        <textarea className="field" value={address} onChange={e => setAddress(e.target.value)} minLength={8} required />
        <label className="field-label">Delivery area</label>
        <select className="field" value={area} onChange={e => setArea(e.target.value)}>
          <option value="INSIDE_DHAKA">Inside Dhaka</option>
          <option value="OUTSIDE_DHAKA">Outside Dhaka</option>
        </select>
        <label className="field-label">Payment method to validate</label>
        <select className="field" value={paymentMethod} onChange={e => setPaymentMethod(e.target.value)}>
          <option value="COD">Cash on Delivery</option>
          <option value="SSLCOMMERZ">SSLCommerz</option>
          <option value="BKASH">bKash manual</option>
          <option value="NAGAD">Nagad manual</option>
        </select>
        {error && <p className="form-error" role="alert">{error}</p>}
        <button className="button button-dark" type="submit" disabled={busy || !productId}>
          {busy ? 'Checking…' : 'Validate safely (no order)'}
        </button>
      </form>
      {preview && <section style={{ marginTop: 24 }} aria-live="polite">
        <h2>Safe checkout preview</h2>
        <p>{preview.message}</p>
        {preview.items.map((item, index) => <div className="sum-row" key={index}><span>{item.name} × {item.qty}</span><b>{money(item.lineTotal)}</b></div>)}
        <div className="sum-row"><span>Subtotal</span><b>{money(preview.subtotal)}</b></div>
        <div className="sum-row"><span>Delivery</span><b>{money(preview.shipping)}</b></div>
        <div className="sum-row total"><span>Total</span><b>{money(preview.total)}</b></div>
        <h3>Side-effect safety check</h3>
        <ul>
          <li>Order created: No</li><li>Stock changed: No</li>
          <li>Payment requested: No</li><li>Email sent: No</li>
        </ul>
      </section>}
    </div>
  );
}
