'use client';
import Link from 'next/link';
import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { useCart } from './cart-store';
import { taka } from '@/lib/format';
import { useLocale } from './locale-provider';

type SavedAddress = {id:string;label:string;recipient:string;phone:string;address:string;district:string;isDefault:boolean};
type Cfg = {
  shipInside: number; shipOutside: number; freeShipOver: number;
  cod: boolean; ssl: boolean; bkash: boolean; bkashNumber: string; nagad: boolean; nagadNumber: string;
};

export function CheckoutForm({ cfg, savedAddresses = [] }: { cfg: Cfg; savedAddresses?: SavedAddress[] }) {
  const { items, ready, subtotal, clear } = useCart();
  const { t } = useLocale();
  const router = useRouter();
  const methods = [
    cfg.cod && { id: 'COD', title: t('Cash on Delivery'), hint: t('Pay when you receive the product') },
    cfg.ssl && { id: 'SSLCOMMERZ', title: t('Online Payment'), hint: t('Card, bKash, Nagad, Rocket, Banking') },
    cfg.bkash && { id: 'BKASH', title: t('bKash (Send Money)'), hint: `Send to ${cfg.bkashNumber}` },
    cfg.nagad && { id: 'NAGAD', title: t('Nagad (Send Money)'), hint: `Send to ${cfg.nagadNumber}` },
  ].filter(Boolean) as { id: string; title: string; hint: string }[];

  const initialAddress = savedAddresses.find(a=>a.isDefault) || savedAddresses[0];
  const [addressId,setAddressId]=useState(initialAddress?.id||'');
  const [delivery,setDelivery]=useState({name:initialAddress?.recipient||'',phone:initialAddress?.phone||'',address:initialAddress?.address||'',district:initialAddress?.district||''});
  const [area, setArea] = useState<'INSIDE_DHAKA' | 'OUTSIDE_DHAKA'>('INSIDE_DHAKA');
  const [method, setMethod] = useState(methods[0]?.id || '');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [acceptedTerms, setAcceptedTerms] = useState(false);

  const free = cfg.freeShipOver > 0 && subtotal >= cfg.freeShipOver;
  const shipping = free ? 0 : area === 'INSIDE_DHAKA' ? cfg.shipInside : cfg.shipOutside;

  if (!ready) return <p className="muted">{t('Loading…')}</p>;
  if (items.length === 0)
    return <div className="empty-state"><h1>{t("Cart is empty")}</h1><Link href="/shop" className="button button-dark" style={{ marginTop: 20 }}>{t("View Products")}</Link></div>;
  if (methods.length === 0) return <p className="muted">{t('No payment method is available right now. Please try again later.')}</p>;

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!acceptedTerms) { setError(t('Please accept the Terms & Conditions before placing your order.')); return; }
    setError('');
    setBusy(true);
    const f = new FormData(e.currentTarget);
    const body = {
      acceptedTerms,
      items: items.map((i) => ({ id: i.id, qty: i.qty })),
      addressId: addressId || undefined,
      name: delivery.name || f.get('name'), phone: delivery.phone || f.get('phone'), email: f.get('email') || '',
      address: delivery.address || f.get('address'), district: delivery.district || f.get('district'), area, note: f.get('note') || '',
      paymentMethod: method, trxId: f.get('trxId') || '', senderNumber: f.get('senderNumber') || '',
      website: f.get('website') || '',
    };
    try {
      const res = await fetch('/api/checkout', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || 'Something went wrong');
      if (data.gatewayUrl) { window.location.href = data.gatewayUrl; return; }
      clear();
      router.push(`/order/${data.number}?token=${data.accessToken}`);
    } catch (err) {
      const message = err instanceof Error ? err.message : 'Something went wrong';
      if (method === 'SSLCOMMERZ' && message.toLowerCase().includes('payment gateway')) {
        const fallback = methods.find((m) => m.id !== 'SSLCOMMERZ');
        if (fallback) {
          setMethod(fallback.id);
          setError(`Online Payment is temporarily unavailable. We selected ${fallback.title} instead. Please review the payment method and submit your order again.`);
        } else {
          setError('Online Payment is temporarily unavailable. Please contact support or try again later.');
        }
      } else {
        setError(message);
      }
      setBusy(false);
    }
  }

  const manual = method === 'BKASH' || method === 'NAGAD';
  return (
    <form className="checkout-grid" onSubmit={submit}>
      <div>
        <h2 className="sub-title">{t("Delivery Information")}</h2>
        {savedAddresses.length>0&&<label className="field">{t("Saved delivery address")}<select value={addressId} onChange={e=>{const a=savedAddresses.find(x=>x.id===e.target.value);setAddressId(e.target.value);setDelivery(a?{name:a.recipient,phone:a.phone,address:a.address,district:a.district}:{name:'',phone:'',address:'',district:''});}}>{savedAddresses.map(a=><option key={a.id} value={a.id}>{a.label}{a.isDefault?' (Default)':''} — {a.address}, {a.district}</option>)}</select></label>}
        <input className="field" name="name" placeholder="Your name *" value={delivery.name} onChange={e=>setDelivery(d=>({...d,name:e.target.value}))} required />
        <input className="field" name="phone" placeholder="Mobile number * (01XXXXXXXXX)" inputMode="tel" value={delivery.phone} onChange={e=>setDelivery(d=>({...d,phone:e.target.value}))} required />
        <input className="field" name="email" type="email" placeholder="Email (optional, for order confirmation)" />
        <input className="field" name="district" placeholder="District / Thana *" value={delivery.district} onChange={e=>setDelivery(d=>({...d,district:e.target.value}))} required />
        <textarea className="field" name="address" rows={3} placeholder="Full address (house, road, area) *" value={delivery.address} onChange={e=>setDelivery(d=>({...d,address:e.target.value}))} required />
        <textarea className="field" name="note" rows={2} placeholder="Order note (optional)" />
        <input name="website" tabIndex={-1} autoComplete="off" style={{ position: 'absolute', left: '-9999px' }} aria-hidden />

        <h2 className="sub-title">{t("Delivery Area")}</h2>
        <div className="choice-row">
          <label className={`choice ${area === 'INSIDE_DHAKA' ? 'on' : ''}`}><input type="radio" checked={area === 'INSIDE_DHAKA'} onChange={() => setArea('INSIDE_DHAKA')} / >{t('Inside Dhaka')} <b>{taka(cfg.shipInside)}</b></label>
          <label className={`choice ${area === 'OUTSIDE_DHAKA' ? 'on' : ''}`}><input type="radio" checked={area === 'OUTSIDE_DHAKA'} onChange={() => setArea('OUTSIDE_DHAKA')} / >{t('Outside Dhaka')} <b>{taka(cfg.shipOutside)}</b></label>
        </div>

        <h2 className="sub-title">{t("Payment Method")}</h2>
        {methods.map((m) => (
          <label key={m.id} className={`choice block ${method === m.id ? 'on' : ''}`}>
            <input type="radio" checked={method === m.id} onChange={() => setMethod(m.id)} />
            <span><b>{m.title}</b><small>{m.hint}</small></span>
          </label>
        ))}
        {manual && (
          <div className="manual-box">
            <p>{t('Please send')} {taka(subtotal + shipping)} {t('to')} <b>{method === 'BKASH' ? cfg.bkashNumber : cfg.nagadNumber}</b> {t('via Send Money, then enter the details below. We will verify and confirm your order.')}</p>
            <input className="field" name="senderNumber" placeholder={t('Number you sent from *')} required />
            <input className="field" name="trxId" placeholder={t('Transaction ID *')} required />
          </div>
        )}
      </div>

      <aside className="summary">
        <h2 className="sub-title" style={{ marginTop: 0 }}>{t("Order Summary")}</h2>
        {items.map((i) => (
          <div className="sum-row" key={i.id}><span>{i.name} × {i.qty}</span><b>{taka(i.price * i.qty)}</b></div>
        ))}
        <div className="sum-row"><span>{t('Subtotal')}</span><b>{taka(subtotal)}</b></div>
        <div className="sum-row"><span>{t("Delivery Charge")}</span><b>{shipping === 0 ? 'Free' : taka(shipping)}</b></div>
        <div className="sum-row total"><span>{t('Total')}</span><b>{taka(subtotal + shipping)}</b></div>
        {error && <p className="form-error">{error}</p>}
        <button className="button button-dark" style={{ width: '100%', marginTop: 14 }} disabled={busy}>
          {busy ? t('Please wait…') : method === 'SSLCOMMERZ' ? t('Go to Payment') : t('Confirm Order')}
        </button>
        <label className="checkout-terms"><input type="checkbox" checked={acceptedTerms} onChange={(e) => setAcceptedTerms(e.target.checked)} required /><span>{t('I have read and agree to the')} <Link href="/pages/terms" target="_blank"><u>{t('Terms & Conditions')}</u></Link>.</span></label>
      </aside>
    </form>
  );
}
