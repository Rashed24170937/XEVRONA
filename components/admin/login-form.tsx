'use client';
import {useState} from 'react';

export function LoginForm({portal}:{portal:'admin'|'super'}) {
  const [step,setStep]=useState<'credentials'|'code'>('credentials');
  const [email,setEmail]=useState('');
  const [password,setPassword]=useState('');
  const [code,setCode]=useState('');
  const [msg,setMsg]=useState('');
  const [busy,setBusy]=useState(false);

  async function post(url:string,body:object) {
    const r=await fetch(url,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
    return {ok:r.ok,data:await r.json().catch(()=>({}))};
  }

  async function send(e?:React.FormEvent) {
    e?.preventDefault(); setBusy(true); setMsg('');
    if(portal==='super') {
      const r=await post('/api/auth/super-login',{email,password});
      if(r.ok){window.location.href=r.data.redirect||'/super';return}
      setBusy(false);setMsg(r.data.error||'Invalid email or password');
      return;
    }
    const r=await post('/api/auth/request',{email,password,portal:'admin'});
    setBusy(false);
    if(!r.ok) return setMsg(r.data.error||'Invalid email or password');
    setStep('code');
    setMsg('A 6-digit verification code has been sent to your email. Check your inbox and spam folder.');
  }

  async function verify(e:React.FormEvent) {
    e.preventDefault(); setBusy(true); setMsg('');
    const r=await post('/api/auth/verify',{email,code,portal:'admin'});
    if(r.ok){window.location.href=r.data.redirect||'/admin';return}
    setBusy(false);setMsg(r.data.error||'Wrong code');
  }

  if(step==='credentials') return <form onSubmit={send}>
    <label className="lbl">Email</label>
    <input className="field" type="email" required autoFocus autoComplete="username" value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@example.com"/>
    <label className="lbl">Password</label>
    <input className="field" type="password" required autoComplete="current-password" value={password} onChange={e=>setPassword(e.target.value)} placeholder="Enter your password"/>
    {msg&&<p className="form-error">{msg}</p>}
    <button className="button button-dark" style={{width:'100%',marginTop:10}} disabled={busy}>{busy?(portal==='super'?'Logging in…':'Checking…'):(portal==='super'?'Log In':'Continue')}</button>
    {portal==='admin'&&<p className="muted">After your password is verified, an email verification code is required to enter the Admin Panel.</p>}
  </form>;

  return <form onSubmit={verify}>
    <label className="lbl">Email verification code</label>
    <input className="field code-input" inputMode="numeric" maxLength={6} required autoFocus value={code} onChange={e=>setCode(e.target.value.replace(/\D/g,''))} placeholder="••••••"/>
    {msg&&<p className="muted">{msg}</p>}
    <button className="button button-dark" style={{width:'100%',marginTop:10}} disabled={busy||code.length!==6}>{busy?'Verifying…':'Verify & Log In'}</button>
    <button type="button" className="link-btn" disabled={busy} onClick={()=>send()}>Resend code</button>
    <button type="button" className="link-btn" disabled={busy} onClick={()=>{setStep('credentials');setCode('');setMsg('')}}>Back</button>
  </form>;
}
