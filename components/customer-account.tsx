'use client';
import { useRef, useState } from 'react';
import Link from 'next/link';
import { Camera, UserRound, MapPin, ShieldCheck, LogOut, ShoppingBag, Save, LockKeyhole, Trash2, CheckCircle2 } from 'lucide-react';

type Customer = {
  name:string; email:string; image:string|null; phone:string|null; gender:string|null; dateOfBirth:string;
  shippingAddress:string|null; shippingCity:string|null; shippingPostalCode:string|null; shippingCountry:string;
  twoFactorEnabled:boolean; googleConnected:boolean; facebookConnected:boolean; hasPassword:boolean;
};
export function CustomerAccount({customer}:{customer:Customer}) {
  const [data,setData]=useState(customer), [busy,setBusy]=useState(false), [notice,setNotice]=useState(''), [error,setError]=useState('');
  const [activeSection,setActiveSection]=useState<'personal'|'address'|'security'>('personal');
  const [passwords,setPasswords]=useState({current:'',next:'',confirm:''});
  const [twoFactorCode,setTwoFactorCode]=useState('');
  const [twoFactorPending,setTwoFactorPending]=useState<boolean|null>(null);
  const photoInput=useRef<HTMLInputElement>(null);
  const update=(key:string,value:string)=>setData(d=>({...d,[key]:value}));
  async function saveProfile(){
    setBusy(true);setError('');setNotice('');
    try { const r=await fetch('/api/customer/profile',{method:'PATCH',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)}); const j=await r.json(); if(!r.ok)throw new Error(j.error||'Could not save profile');setNotice('Personal information saved successfully.'); }
    catch(e){setError(e instanceof Error?e.message:'Something went wrong');} finally{setBusy(false);}
  }
  async function requestTwoFactor(enabled:boolean){setBusy(true);setError('');setNotice('');try{const r=await fetch('/api/customer/2fa/request',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({enabled})});const j=await r.json();if(!r.ok)throw new Error(j.error||'Could not send verification code');setTwoFactorPending(enabled);setNotice('A confirmation code was sent to your email.');}catch(e){setError(e instanceof Error?e.message:'Could not send code');}finally{setBusy(false);}}
  async function verifyTwoFactor(){setBusy(true);setError('');try{const r=await fetch('/api/customer/2fa/verify',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({enabled:twoFactorPending,code:twoFactorCode})});const j=await r.json();if(!r.ok)throw new Error(j.error||'Verification failed');setData(d=>({...d,twoFactorEnabled:j.enabled}));setTwoFactorPending(null);setTwoFactorCode('');setNotice(j.enabled?'Two-factor authentication enabled.':'Two-factor authentication disabled.');}catch(e){setError(e instanceof Error?e.message:'Verification failed');}finally{setBusy(false);}}
  async function savePassword(){
    setBusy(true);setError('');setNotice('');
    try { if(passwords.next!==passwords.confirm)throw new Error('New passwords do not match'); const r=await fetch('/api/customer/password',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(passwords)}); const j=await r.json();if(!r.ok)throw new Error(j.error||'Could not change password');setPasswords({current:'',next:'',confirm:''});setData(d=>({...d,hasPassword:true}));setNotice(data.hasPassword?'Password changed successfully.':'Password created successfully.');}
    catch(e){setError(e instanceof Error?e.message:'Something went wrong');}finally{setBusy(false);}
  }
  async function uploadPhoto(file?:File){
    if(!file)return; if(!['image/jpeg','image/png','image/webp'].includes(file.type)){setError('Choose a JPG, PNG or WebP image.');return;}
    if(file.size>5*1024*1024){setError('Image must be 5 MB or smaller.');return;}
    setBusy(true);setError('');setNotice('');
    try{const body=new FormData();body.set('photo',file);const r=await fetch('/api/customer/profile/photo',{method:'POST',body});const j=await r.json();if(!r.ok)throw new Error(j.error||'Photo upload failed');setData(d=>({...d,image:j.image}));setNotice('Profile picture updated.');}
    catch(e){setError(e instanceof Error?e.message:'Photo upload failed');}finally{setBusy(false);}
  }
  async function removePhoto(){
    setBusy(true);setError('');try{const r=await fetch('/api/customer/profile/photo',{method:'DELETE'});const j=await r.json();if(!r.ok)throw new Error(j.error||'Could not remove photo');setData(d=>({...d,image:null}));setNotice('Profile picture removed.');}catch(e){setError(e instanceof Error?e.message:'Could not remove photo');}finally{setBusy(false);}
  }
  return <main className="account-page">
    <div className="account-heading"><div><p className="section-kicker">XEVRONA / YOUR SPACE</p><h1>My Account</h1><p>Manage your personal details, delivery address and account security.</p></div><Link href="/shop" className="account-shop"><ShoppingBag size={16}/> Continue shopping</Link></div>
    <div className="account-layout">
      <aside className="account-side"><div className="account-identity"><div className="account-avatar">{data.image?<img src={data.image} alt="Profile"/>:<UserRound/>}</div><strong>{data.name||'Your profile'}</strong><span>{data.email}</span></div><a href="#personal" aria-current={activeSection==='personal'?'page':undefined} onClick={e=>{e.preventDefault();setActiveSection('personal');}}><UserRound/> Personal information</a><a href="#address" aria-current={activeSection==='address'?'page':undefined} onClick={e=>{e.preventDefault();setActiveSection('address');}}><MapPin/> Address book</a><a href="#security" aria-current={activeSection==='security'?'page':undefined} onClick={e=>{e.preventDefault();setActiveSection('security');}}><ShieldCheck/> Security & Login</a><form action="/api/customer/logout" method="post"><button><LogOut/> Logout</button></form></aside>
      <div className="account-main">
        {notice&&<div className="account-alert success"><CheckCircle2 size={17}/>{notice}</div>}{error&&<div className="account-alert error">{error}</div>}
        {activeSection==='personal'&&<section className="account-card" id="personal"><div className="account-section-title"><div><span>01 / PROFILE</span><h2>Personal Information</h2><p>Your details help us personalize your shopping experience.</p></div></div>
          <div className="profile-photo-row"><div className="account-avatar large">{data.image?<img src={data.image} alt="Profile"/>:<UserRound/>}</div><div><b>Profile picture</b><p>JPG, PNG or WebP · Maximum 5 MB</p><button type="button" className="account-button secondary" disabled={busy} onClick={()=>photoInput.current?.click()}><Camera size={15}/> {data.image?'Change photo':'Upload photo'}</button>{data.image&&<button type="button" className="account-text-danger" disabled={busy} onClick={removePhoto}><Trash2 size={14}/> Remove</button>}<input ref={photoInput} hidden type="file" accept="image/jpeg,image/png,image/webp" onChange={e=>uploadPhoto(e.target.files?.[0])}/></div></div>
          <div className="account-fields"><label>Full Name<input value={data.name} onChange={e=>update('name',e.target.value)} maxLength={80}/></label><label>Email Address<input value={data.email} disabled/><small>Email address is your verified sign-in ID.</small></label><label>Phone Number<input value={data.phone||''} onChange={e=>update('phone',e.target.value)} placeholder="+880 1XXXXXXXXX"/></label><label>Gender<select value={data.gender||''} onChange={e=>update('gender',e.target.value)}><option value="">Select gender</option><option>Female</option><option>Male</option><option>Prefer not to say</option></select></label><label>Date of Birth<input type="date" value={data.dateOfBirth} onChange={e=>update('dateOfBirth',e.target.value)}/></label></div>
          <button className="account-button primary" disabled={busy} onClick={saveProfile}><Save size={16}/> Save changes</button>
        </section>}
        {activeSection==='address'&&<section className="account-card" id="address"><div className="account-section-title"><div><span>02 / DELIVERY</span><h2>Address Book</h2><p>Your default shipping address for future orders.</p></div></div><div className="account-fields"><label className="full">Default Shipping Address<textarea rows={3} value={data.shippingAddress||''} onChange={e=>update('shippingAddress',e.target.value)} placeholder="House, road, area, landmark"/></label><label>City / District<input value={data.shippingCity||''} onChange={e=>update('shippingCity',e.target.value)} placeholder="Dhaka"/></label><label>Postal Code<input value={data.shippingPostalCode||''} onChange={e=>update('shippingPostalCode',e.target.value)}/></label><label>Country<input value={data.shippingCountry} onChange={e=>update('shippingCountry',e.target.value)}/></label></div><button className="account-button primary" disabled={busy} onClick={saveProfile}><Save size={16}/> Save address</button></section>}
        {activeSection==='security'&&<section className="account-card" id="security"><div className="account-section-title"><div><span>03 / PROTECTION</span><h2>Security & Login</h2><p>Keep your account protected and manage connected services.</p></div></div>
          <div className="security-item"><div><b><LockKeyhole/> Change Password</b><p>{data.hasPassword?'Use your current password to change it.':'Create a password for faster sign-in.'}</p></div></div><div className="account-fields">{data.hasPassword&&<label>Current Password<input type="password" autoComplete="current-password" value={passwords.current} onChange={e=>setPasswords(p=>({...p,current:e.target.value}))}/></label>}<label>New Password<input type="password" autoComplete="new-password" minLength={6} maxLength={15} value={passwords.next} onChange={e=>setPasswords(p=>({...p,next:e.target.value}))}/></label><label>Confirm New Password<input type="password" autoComplete="new-password" value={passwords.confirm} onChange={e=>setPasswords(p=>({...p,confirm:e.target.value}))}/></label></div><button className="account-button primary" disabled={busy||(data.hasPassword&&!passwords.current)||!passwords.next||!passwords.confirm} onClick={savePassword}><LockKeyhole size={15}/> {data.hasPassword?'Update password':'Create password'}</button>
          <div className="security-item connected"><div><b><ShieldCheck/> Two-Factor Authentication (2FA)</b><p>Additional verification during sign-in.</p></div><span className="account-status">{data.twoFactorEnabled?'Enabled':'Disabled'}</span></div><div className="account-2fa-controls">{twoFactorPending===null?<button type="button" className="account-button secondary" disabled={busy} onClick={()=>requestTwoFactor(!data.twoFactorEnabled)}>{data.twoFactorEnabled?'Turn off 2FA':'Enable 2FA'}</button>:<><label className="account-2fa-label">Confirmation code<input value={twoFactorCode} onChange={e=>setTwoFactorCode(e.target.value.replace(/\D/g,'').slice(0,6))} inputMode="numeric" maxLength={6} placeholder="6-digit email code"/></label><button type="button" className="account-button primary" disabled={busy||twoFactorCode.length!==6} onClick={verifyTwoFactor}>Verify & {twoFactorPending?'Enable':'Disable'}</button><button type="button" className="account-text-danger" onClick={()=>setTwoFactorPending(null)}>Cancel</button></>}</div><p className="account-note">When enabled, sign-in requires a second email verification code.</p>
          <div className="security-item connected"><div><b>Connected Accounts</b><p>Link a provider using the same email address.</p></div></div><div className="connected-buttons"><a href="/api/customer/oauth/start/google">Google {data.googleConnected?'· Connected':'· Connect'}</a><a href="/api/customer/oauth/start/facebook">Facebook {data.facebookConnected?'· Connected':'· Connect'}</a></div>
        </section>}
        <section className="account-logout"><div><b>Ready to leave?</b><p>You can safely sign out of your XEVRONA account.</p></div><form action="/api/customer/logout" method="post"><button className="account-button dark"><LogOut size={16}/> Logout</button></form></section>
      </div>
    </div>
  </main>;
}