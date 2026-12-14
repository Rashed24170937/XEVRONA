'use client';

import { useState } from 'react';
import { startAuthentication } from '@simplewebauthn/browser';

export function StepUpButton() {
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');

  async function verify() {
    setBusy(true); setMessage('');
    try {
      const optionsResponse = await fetch('/api/auth/passkey/step-up/options', {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ portal: 'super' }),
      });
      const options = await optionsResponse.json().catch(() => ({}));
      if (!optionsResponse.ok) throw new Error(options.error || 'Unable to start passkey verification.');
      const assertion = await startAuthentication({ optionsJSON: options });
      const response = await fetch('/api/auth/passkey/step-up/verify', {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ portal: 'super', response: assertion }),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error || 'Passkey verification failed.');
      setMessage('Verified for 5 minutes.');
    } catch (error) {
      setMessage(error instanceof Error ? error.message : 'Passkey verification was cancelled or failed.');
    } finally { setBusy(false); }
  }

  return (
    <div className="stack" style={{ gap: 3, alignItems: 'flex-end' }}>
      <button type="button" className="button button-light" style={{ padding: '7px 10px', fontSize: 12 }} disabled={busy} onClick={verify}>
        {busy ? 'Verifying…' : 'Verify passkey'}
      </button>
      {message && <small role="status" className="muted">{message}</small>}
    </div>
  );
}
