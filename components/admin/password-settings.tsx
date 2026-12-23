'use client';
import {useState} from 'react';

export function PasswordSettings({hasPassword, currentEmail, portal}:{hasPassword:boolean; currentEmail:string; portal:'admin'|'super'}) {
  const [currentPassword,setCurrentPassword]=useState('');
  const [password,setPassword]=useState('');
  const [confirmPassword,setConfirmPassword]=useState('');
  const [email,setEmail]=useState('');
  const [code,setCode]=useState('');
  const [emailStage,setEmailStage]=useState<'idle'|'sent'>('idle');
  const [message,setMessage]=useState('');
  const [emailMessage,setEmailMessage]=useState('');
  const [busy,setBusy]=useState(false);
  const [emailBusy,setEmailBusy]=useState(false);
  async function submit(e:React.FormEvent) {
    e.preventDefault(); setBusy(true); setMessage('');
    const r=await fetch('/api/auth/password',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({currentPassword,password,confirmPassword})});
    const data=await r.json().catch(()=>({}));setBusy(false);
    if(!r.ok){setMessage(data.error||'Unable to update password.');return}
    setCurrentPassword('');setPassword('');setConfirmPassword('');setMessage('Password saved. Use it at your next login.');
  }
  async function requestEmailCode() {
    setEmailBusy(true);setEmailMessage('');
    const r=await fetch('/api/auth/email-change/request',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email})});
    const data=await r.json().catch(()=>({}));setEmailBusy(false);
    if(!r.ok){setEmailMessage(data.error||'Unable to send verification code.');return}
    setEmailStage('sent');setEmailMessage('A six-digit verification code was sent to the new email address.');
  }
  async function verifyEmail(e:React.FormEvent) {
    e.preventDefault();setEmailBusy(true);setEmailMessage('');
    const r=await fetch('/api/auth/email-change/verify',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,code})});
    const data=await r.json().catch(()=>({}));setEmailBusy(false);
    if(!r.ok){setEmailMessage(data.error||'Unable to change email.');return}
    setCode('');setEmailStage('idle');setEmailMessage('Email updated successfully. Use the new email for your next login.');
  }
  return <>
    <form className="stack" onSubmit={submit}>
      {hasPassword&&<><label className="lbl">Current password</label><input className="field" type="password" autoComplete="current-password" required value={currentPassword} onChange={e=>setCurrentPassword(e.target.value)}/></>}
      <label className="lbl">New password</label><input className="field" type="password" autoComplete="new-password" minLength={6} maxLength={16} required value={password} onChange={e=>setPassword(e.target.value)} placeholder="6–16 characters"/>
      <label className="lbl">Confirm new password</label><input className="field" type="password" autoComplete="new-password" minLength={6} maxLength={16} required value={confirmPassword} onChange={e=>setConfirmPassword(e.target.value)} placeholder="Enter it again"/>
      {message&&<p className="muted">{message}</p>}
      <button className="button button-dark" disabled={busy}>{busy?'Saving…':hasPassword?'Change Password':'Set Password'}</button>
      {!hasPassword&&<p className="muted">{portal === 'super' ? 'Set a password for Super Admin login. Email verification is required each time you sign in.' : 'Set a password; Admin Member login also requires an email verification code.'}</p>}
    </form>
    <div className="stack" style={{marginTop:24}}>
      <h3>Change Login Email</h3><p className="muted">Current email: {currentEmail}</p>
      <label className="lbl">New email address</label><input className="field" type="email" required value={email} placeholder="Enter new email address" disabled={emailStage==='sent'} onChange={e=>setEmail(e.target.value)}/>
      {emailStage==='sent'&&<><label className="lbl">Verification code</label><input className="field" inputMode="numeric" maxLength={6} value={code} onChange={e=>setCode(e.target.value)} placeholder="6-digit code"/></>}
      {emailMessage&&<p className="muted">{emailMessage}</p>}
      {emailStage==='idle'?<button type="button" className="button button-dark" disabled={emailBusy||!email.trim()} onClick={requestEmailCode}>{emailBusy?'Sending…':'Send verification code'}</button>:<div className="row"><button type="button" className="button button-dark" disabled={emailBusy||code.length!==6} onClick={verifyEmail}>{emailBusy?'Verifying…':'Verify & Change Email'}</button><button type="button" className="button" disabled={emailBusy} onClick={()=>{setEmailStage('idle');setCode('');}}>Cancel</button></div>}
    </div>
  </>;
}
