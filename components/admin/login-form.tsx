'use client';
import { useState } from 'react';

export function LoginForm({ portal }: { portal: 'admin' | 'super' }) {
  const [step, setStep] = useState<'email' | 'code'>('email');
  const [email, setEmail] = useState('');
  const [code, setCode] = useState('');
  const [msg, setMsg] = useState('');
  const [busy, setBusy] = useState(false);

  async function post(url: string, body: object) {
    const res = await fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
    return { ok: res.ok, data: await res.json().catch(() => ({})) };
  }

  async function sendCode(e?: React.FormEvent) {
    e?.preventDefault();
    setBusy(true); setMsg('');
    const r = await post('/api/auth/request', { email, portal });
    setBusy(false);
    if (!r.ok) return setMsg(r.data.error || 'Something went wrong');
    setStep('code');
    setMsg('If the email is authorised, a 6-digit code has been sent. Check your inbox and spam folder.');
  }

  async function verify(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true); setMsg('');
    const r = await post('/api/auth/verify', { email, code, portal });
    if (r.ok) { window.location.href = r.data.redirect; return; }
    setBusy(false);
    setMsg(r.data.error || 'Wrong code');
  }

  return step === 'email' ? (
    <form onSubmit={sendCode}>
      <label className="lbl">Email</label>
      <input className="field" type="email" required autoFocus value={email} onChange={(e) => setEmail(e.target.value)} placeholder="you@example.com" />
      {msg && <p className="form-error">{msg}</p>}
      <button className="button button-dark" style={{ width: '100%' }} disabled={busy}>{busy ? 'Sending…' : 'Send Verification Code'}</button>
    </form>
  ) : (
    <form onSubmit={verify}>
      <label className="lbl">6-digit code</label>
      <input className="field code-input" inputMode="numeric" maxLength={6} required autoFocus value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))} placeholder="••••••" />
      {msg && <p className="muted">{msg}</p>}
      <button className="button button-dark" style={{ width: '100%', marginTop: 10 }} disabled={busy || code.length !== 6}>{busy ? 'Verifying…' : 'Log In'}</button>
      <button type="button" className="link-btn" onClick={() => sendCode()}>Resend code</button>
      <button type="button" className="link-btn" onClick={() => { setStep('email'); setCode(''); setMsg(''); }}>Change email</button>
    </form>
  );
}
