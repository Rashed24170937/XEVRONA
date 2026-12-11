'use client';
import {useState} from 'react';

export function PasswordSettings({hasPassword}:{hasPassword:boolean}) {
  const [currentPassword,setCurrentPassword]=useState('');
  const [password,setPassword]=useState('');
  const [confirmPassword,setConfirmPassword]=useState('');
  const [message,setMessage]=useState('');
  const [busy,setBusy]=useState(false);

  async function submit(e:React.FormEvent) {
    e.preventDefault(); setBusy(true); setMessage('');
    const r=await fetch('/api/auth/password',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({currentPassword,password,confirmPassword})});
    const data=await r.json().catch(()=>({}));
    setBusy(false);
    if(!r.ok){setMessage(data.error||'Unable to update password.');return}
    setCurrentPassword('');setPassword('');setConfirmPassword('');
    setMessage('Password saved. You will need it for your next login.');
  }

  return <form className="stack" onSubmit={submit}>
    {hasPassword&&<><label className="lbl">Current password</label><input className="field" type="password" autoComplete="current-password" required value={currentPassword} onChange={e=>setCurrentPassword(e.target.value)}/></>}
    <label className="lbl">New password</label>
    <input className="field" type="password" autoComplete="new-password" minLength={12} maxLength={128} required value={password} onChange={e=>setPassword(e.target.value)} placeholder="At least 12 characters"/>
    <label className="lbl">Confirm new password</label>
    <input className="field" type="password" autoComplete="new-password" minLength={12} maxLength={128} required value={confirmPassword} onChange={e=>setConfirmPassword(e.target.value)} placeholder="Enter it again"/>
    {message&&<p className="muted">{message}</p>}
    <button className="button button-dark" disabled={busy}>{busy?'Saving…':hasPassword?'Change Password':'Set Password'}</button>
    {!hasPassword&&<p className="muted">Set a password now. Future logins will require your email, password, and a verification code sent to your email.</p>}
  </form>;
}
