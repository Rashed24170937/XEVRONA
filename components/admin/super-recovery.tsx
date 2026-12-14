'use client';

import { useEffect, useState } from 'react';
import { startAuthentication } from '@simplewebauthn/browser';

type RecoveryRequest = {
  id: string;
  reason: string;
  createdAt: string;
  expiresAt: string;
  target: { name: string; email: string };
  requester: { name: string; email: string };
};

export function SuperAdminRecovery() {
  const [reason, setReason] = useState('');
  const [requestId, setRequestId] = useState('');
  const [code, setCode] = useState('');
  const [requests, setRequests] = useState<RecoveryRequest[]>([]);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');

  async function loadRequests() {
    try {
      const response = await fetch('/api/auth/recovery/requests', { cache: 'no-store' });
      const result = await response.json().catch(() => ({}));
      if (response.ok) { setRequests(result.requests || []); if (result.ownRequest) setRequestId(result.ownRequest.id); }
    } catch { /* Keep the panel usable if the queue is temporarily unavailable. */ }
  }

  useEffect(() => { void loadRequests(); }, []);

  async function requestRecovery() {
    setBusy(true); setMessage('');
    try {
      const response = await fetch('/api/auth/recovery/request', {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ reason }),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error || 'Could not request recovery.');
      setRequestId(result.request.id);
      setReason('');
      setMessage('Request created. A different Super Admin must approve it.');
      await loadRequests();
    } catch (error) { setMessage(error instanceof Error ? error.message : 'Could not request recovery.'); }
    finally { setBusy(false); }
  }

  async function performStepUp() {
    const optionsResponse = await fetch('/api/auth/passkey/step-up/options', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ portal: 'super' }),
    });
    const options = await optionsResponse.json().catch(() => ({}));
    if (!optionsResponse.ok) throw new Error(options.error || 'Unable to start passkey step-up.');
    const assertion = await startAuthentication({ optionsJSON: options });
    const verifyResponse = await fetch('/api/auth/passkey/step-up/verify', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ portal: 'super', response: assertion }),
    });
    const verified = await verifyResponse.json().catch(() => ({}));
    if (!verifyResponse.ok) throw new Error(verified.error || 'Passkey step-up failed.');
  }

  async function approve(id: string) {
    setBusy(true); setMessage('');
    try {
      await performStepUp();
      const response = await fetch('/api/auth/recovery/approve', {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ id }),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error || 'Could not approve recovery.');
      setMessage('Approved. The one-time recovery code was emailed to the requesting Super Admin.');
      await loadRequests();
    } catch (error) { setMessage(error instanceof Error ? error.message : 'Could not approve recovery.'); }
    finally { setBusy(false); }
  }

  async function consumeRecovery() {
    setBusy(true); setMessage('');
    try {
      const response = await fetch('/api/auth/recovery/consume', {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ id: requestId, code }),
      });
      const result = await response.json().catch(() => ({}));
      if (!response.ok) throw new Error(result.error || 'Recovery failed.');
      setCode('');
      setMessage('Recovery completed. All registered passkeys were removed; register a new passkey after signing in again.');
    } catch (error) { setMessage(error instanceof Error ? error.message : 'Recovery failed.'); }
    finally { setBusy(false); }
  }

  return (
    <section className="stack">
      <p className="muted">Passkey recovery requires two different active Super Admins. The requester cannot approve their own request. Approval sends a single-use code to the requester's registered email; the code expires after 15 minutes.</p>
      <label><span className="lbl">Reason for recovery</span><textarea className="field" rows={3} maxLength={500} value={reason} onChange={(event) => setReason(event.target.value)} placeholder="Explain why passkey recovery is needed (12–500 characters)." /></label>
      <div><button type="button" className="button button-dark" disabled={busy || reason.trim().length < 12} onClick={requestRecovery}>{busy ? 'Please wait…' : 'Request passkey recovery'}</button></div>
      {requestId && <div className="stack">
        <p className="muted">Recovery request ID: <b>{requestId}</b></p>
        <label><span className="lbl">One-time recovery code</span><input className="field" inputMode="numeric" autoComplete="one-time-code" maxLength={8} value={code} onChange={(event) => setCode(event.target.value.replace(/\D/g, '').slice(0, 8))} placeholder="8-digit code" /></label>
        <div><button type="button" className="button button-dark" disabled={busy || code.length !== 8} onClick={consumeRecovery}>Use recovery code</button></div>
      </div>}
      <div className="stack">
        <h3>Requests awaiting your independent approval</h3>
        {requests.length === 0 ? <p className="muted">No pending requests.</p> : requests.map((item) => (
          <article className="log" key={item.id}>
            <b>{item.target.name} · {item.target.email}</b>
            <small>Requested by {item.requester.name} · {new Date(item.createdAt).toLocaleString()}</small>
            <p>{item.reason}</p>
            <button type="button" className="button button-light" disabled={busy} onClick={() => approve(item.id)}>Approve and email recovery code</button>
          </article>
        ))}
      </div>
      {message && <p className="muted" role="status">{message}</p>}
    </section>
  );
}
