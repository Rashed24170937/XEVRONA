'use client';
import { useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useLocale } from './locale-provider';

export function CustomerLogin() {
  const { t } = useLocale();
  const search = useSearchParams();
  const [email,setEmail]=useState(()=>search.get('email')||''), [name,setName]=useState(''), [code,setCode]=useState(''), [password,setPassword]=useState('');
  const [step,setStep]=useState<'email'|'code'|'second'>(search.get('step')==='second'?'second':'email'), [mode,setMode]=useState<'password'|'otp'>('password'), [busy,setBusy]=useState(false), [error,setError]=useState('');
  const providerError = search.get('error');
  const providerMessage = providerError === 'provider-not-configured' ? 'This sign-in option is not configured yet.'
    : providerError === 'account-link-required' ? 'An account already exists with this email. Sign in with email code first.'
    : providerError === 'too-many-codes' ? 'Too many verification requests. Please try again in 10 minutes.'
    : providerError === 'verification-email-failed' ? 'We could not send your security code. Please try signing in again.'
    : providerError ? 'Sign-in was not completed. Please try again.' : '';
  async function request(e: React.FormEvent) {
    e.preventDefault(); setBusy(true); setError('');
    try {
      const r=await fetch('/api/customer/otp/request',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,name:name.trim()||undefined})});
      const d=await r.json(); if(!r.ok) throw new Error(d.error||'Could not send code');
      setStep('code');
    } catch(e) { setError(e instanceof Error?e.message:'Please try again'); } finally { setBusy(false); }
  }
  async function passwordLogin(e: React.FormEvent) {
    e.preventDefault(); setBusy(true); setError('');
    try {
      const r=await fetch('/api/customer/password-login',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password})});
      const d=await r.json(); if(!r.ok) throw new Error(d.error||'Could not sign in');
      setStep('code'); setPassword('');
    } catch(e) { setError(e instanceof Error?e.message:'Please try again'); } finally { setBusy(false); }
  }
  async function verify(e: React.FormEvent) {
    e.preventDefault(); setBusy(true); setError('');
    try {
      const r=await fetch('/api/customer/otp/verify',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,code,name:name.trim()||undefined})});
      const d=await r.json(); if(!r.ok) throw new Error(d.error||'Invalid code');
      if(d.secondFactorRequired){setStep('second');setCode('');setError('');setBusy(false);return;}
      window.location.href=d.redirect||'/account';
    } catch(e) { setError(e instanceof Error?e.message:'Please try again'); setBusy(false); }
  }
  return <div className="page-shell"><div className="form-card">
    <p className="section-kicker">{t("WELCOME TO XEVRONA")}</p><h1>{step==='email'?t('Sign in or create account'):step==='second'?t('Additional verification'):t('Check your email')}</h1>
    <p className="muted">{step==='email'?t('Sign in with your email and password, or create an account using an email code.'):step==='second'?t('Enter the second verification code sent to your email.'):t('Enter the 6-digit code we sent. It expires in 10 minutes.')}</p>
    {providerMessage && <p className="form-error">{t(providerMessage)}</p>}
    {step==='email' ? <>
      <a className="button button-outline" style={{width:'100%',marginTop:18}} href="/api/customer/oauth/start/google">{t("Continue with Google")}</a>
      <a className="button button-outline" style={{width:'100%',marginTop:10}} href="/api/customer/oauth/start/facebook">{t("Continue with Facebook")}</a>
      <div style={{display:'flex',alignItems:'center',gap:12,margin:'20px 0',color:'#888',fontSize:12}}><span style={{height:1,background:'#ddd',flex:1}}/>{t("OR CONTINUE WITH EMAIL")}<span style={{height:1,background:'#ddd',flex:1}}/></div>
      {mode==='password' ? <form onSubmit={passwordLogin}>
        <label className="lbl">{t("Email address")}</label><input className="field" type="email" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@example.com" autoComplete="email"/>
        <label className="lbl">{t("Password")}</label><input className="field" type="password" required minLength={6} maxLength={15} value={password} onChange={e=>setPassword(e.target.value)} autoComplete="current-password"/>
        {error && <p className="form-error">{error}</p>}
        <button className="button button-dark" style={{width:'100%'}} disabled={busy}>{busy?t('Checking…'):t('Sign in with password')}</button>
        <button type="button" className="link-btn" style={{marginTop:14}} onClick={()=>{setMode('otp');setError('');}}>{t("New customer? Create account with email code")}</button>
      </form> : <form onSubmit={request}>
        <label className="lbl">{t("Your name")}</label><input className="field" value={name} onChange={e=>setName(e.target.value)} maxLength={80} placeholder={t('Your name')}/>
        <label className="lbl">{t("Email address")}</label><input className="field" type="email" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@example.com" autoComplete="email"/>
        {error && <p className="form-error">{error}</p>}
        <button className="button button-dark" style={{width:'100%'}} disabled={busy}>{busy?t('Sending…'):t('Create account / Send email code')}</button>
        <button type="button" className="link-btn" style={{marginTop:14}} onClick={()=>{setMode('password');setError('');}}>{t("Already have an account? Sign in")}</button>
      </form>}
    </> : <form onSubmit={verify}>
      <label className="lbl">{step==='second'?t('Second security code sent to '):t('6-digit code sent to ')}{email}</label><input className="field code-input" inputMode="numeric" autoComplete="one-time-code" maxLength={6} required value={code} onChange={e=>setCode(e.target.value.replace(/\D/g,'').slice(0,6))} placeholder="••••••"/>
      {error && <p className="form-error">{error}</p>}
      <button className="button button-dark" style={{width:'100%'}} disabled={busy||code.length!==6}>{busy?t('Verifying…'):step==='second'?t('Verify & Sign In'):t('Verify & Continue')}</button>
      <button type="button" className="link-btn" style={{marginTop:14}} onClick={()=>{setStep('email');setCode('');setPassword('');setError('');}}>{t("Back to sign in")}</button>
    </form>}
    <p className="muted" style={{marginTop:20}}>{t('By continuing, you agree to our')} <Link href="/pages/terms"><u>{t('Terms & Conditions')}</u></Link>.</p>
  </div></div>;
}
