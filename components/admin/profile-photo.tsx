'use client';
import { useRef, useState } from 'react';

export function ProfilePhoto({ initialImage, name }: { initialImage: string | null; name: string }) {
  const [image, setImage] = useState(initialImage);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');
  const input = useRef<HTMLInputElement>(null);
  async function upload(file?: File) {
    if (!file) return;
    setBusy(true); setMessage('');
    const form = new FormData(); form.append('photo', file);
    const response = await fetch('/api/staff/profile/photo', { method: 'POST', body: form });
    const data = await response.json().catch(() => ({}));
    setBusy(false);
    if (!response.ok) { setMessage(data.error || 'Upload failed.'); return; }
    setImage(data.image); setMessage('Profile photo updated.');
  }
  async function remove() {
    setBusy(true); setMessage('');
    const response = await fetch('/api/staff/profile/photo', { method: 'DELETE' });
    const data = await response.json().catch(() => ({}));
    setBusy(false);
    if (!response.ok) { setMessage(data.error || 'Could not remove photo.'); return; }
    setImage(null); setMessage('Profile photo removed.');
  }
  return <section className="profile-photo-row">
    <div className="staff-avatar">{image ? <img src={image} alt="Profile photo" /> : <span>{name.trim().charAt(0).toUpperCase() || 'A'}</span>}</div>
    <div className="profile-photo-actions">
      <b>Profile Photo</b><p>JPG, PNG or WebP · Maximum 5 MB</p>
      <div className="row">
        <button type="button" className="button button-outline sm" disabled={busy} onClick={() => input.current?.click()}>{busy ? 'Please wait…' : image ? 'Change Photo' : 'Upload Photo'}</button>
        {image && <button type="button" className="button button-outline sm" disabled={busy} onClick={remove}>Remove</button>}
      </div>
      <input ref={input} hidden type="file" accept="image/jpeg,image/png,image/webp" onChange={e => { void upload(e.target.files?.[0]); e.currentTarget.value = ''; }} />
      {message && <p className="muted" role="status">{message}</p>}
    </div>
  </section>;
}
