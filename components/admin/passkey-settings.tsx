'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { startRegistration } from '@simplewebauthn/browser';

type PasskeyItem = {
  id: string;
  name: string;
  deviceType: string | null;
  backedUp: boolean;
  createdAt: string;
  lastUsedAt: string | null;
};

export function PasskeySettings({ portal, passkeys }: { portal: 'admin' | 'super'; passkeys: PasskeyItem[] }) {
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');
  const router = useRouter();

  async function registerPasskey() {
    setBusy(true);
    setMessage('');
    try {
      const optionsResponse = await fetch('/api/auth/passkey/register/options', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ portal }),
      });
      const options = await optionsResponse.json().catch(() => ({}));
      if (!optionsResponse.ok) throw new Error(options.error || 'Unable to start passkey registration.');

      const response = await startRegistration({ optionsJSON: options });
      const verifyResponse = await fetch('/api/auth/passkey/register/verify', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ portal, response, name: 'My passkey' }),
      });
      const result = await verifyResponse.json().catch(() => ({}));
      if (!verifyResponse.ok) throw new Error(result.error || 'Passkey registration failed.');

      setMessage('Passkey added successfully.');
      router.refresh();
    } catch (error) {
      setMessage(error instanceof Error ? error.message : 'Passkey registration was cancelled or failed.');
    } finally {
      setBusy(false);
    }
  }

  async function removePasskey(id: string) {
    if (!window.confirm('Remove this passkey from your XEVRONA account?')) return;
    setBusy(true);
    setMessage('');
    try {
      const response = await fetch('/api/auth/passkey/manage', {
        method: 'DELETE',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ id, portal }),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error || 'Unable to remove passkey.');
      setMessage('Passkey removed.');
      router.refresh();
    } catch (error) {
      setMessage(error instanceof Error ? error.message : 'Unable to remove passkey.');
    } finally {
      setBusy(false);
    }
  }

  return (
    <section className="stack">
      <p className="muted">Passkeys use your device screen lock, fingerprint, face recognition, or a security key. Register only on a device you control. A recent email-verified sign-in is required to add or remove a passkey.</p>
      {passkeys.length > 0 ? (
        <ul className="log">
          {passkeys.map((key) => (
            <li key={key.id}>
              <b>{key.name}</b>
              <span>{key.deviceType || 'Authenticator'}{key.backedUp ? ' · Synced/backup eligible' : ''}</span>
              <small>Added {new Date(key.createdAt).toLocaleString()} · Last used {key.lastUsedAt ? new Date(key.lastUsedAt).toLocaleString() : 'Never'}</small>
              <button type="button" className="link-btn" disabled={busy} onClick={() => removePasskey(key.id)}>Remove</button>
            </li>
          ))}
        </ul>
      ) : <p className="muted">No passkeys registered yet.</p>}
      <div>
        <button type="button" className="button button-dark" disabled={busy} onClick={registerPasskey}>
          {busy ? 'Please wait…' : 'Add a passkey'}
        </button>
      </div>
      {message && <p className="muted" role="status">{message}</p>}
    </section>
  );
}
