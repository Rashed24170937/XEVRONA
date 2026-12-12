import { lookup } from 'node:dns/promises';
import { connect as tlsConnect } from 'node:tls';
import { NextResponse } from 'next/server';
import { getStaff } from '@/lib/auth';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';

const TARGET = 'sandbox.sslcommerz.com';

async function checkGateway() {
  const startedAt = Date.now();
  let addresses: string[] = [];

  try {
    const resolved = await lookup(TARGET, { all: true, verbatim: true });
    addresses = resolved.map((entry) => entry.address);
  } catch (error) {
    const code = error && typeof error === 'object' && 'code' in error
      ? String(error.code)
      : 'DNS_ERROR';
    return { dns: 'failed', tls: 'not_tested', error: code, elapsedMs: Date.now() - startedAt };
  }

  const tlsStartedAt = Date.now();
  const tls = await new Promise<{ status: 'connected' | 'failed'; error?: string; elapsedMs: number }>((resolve) => {
    let settled = false;
    const finish = (result: { status: 'connected' | 'failed'; error?: string }) => {
      if (settled) return;
      settled = true;
      socket.destroy();
      resolve({ ...result, elapsedMs: Date.now() - tlsStartedAt });
    };

    const socket = tlsConnect({ host: TARGET, port: 443, servername: TARGET });
    socket.setTimeout(8000, () => finish({ status: 'failed', error: 'TLS_TIMEOUT' }));
    socket.once('secureConnect', () => finish({ status: 'connected' }));
    socket.once('error', (error) => {
      const code = 'code' in error ? String(error.code) : 'TLS_ERROR';
      finish({ status: 'failed', error: code });
    });
  });

  return {
    host: TARGET,
    dns: 'resolved',
    addresses,
    tls: tls.status,
    ...(tls.error ? { error: tls.error } : {}),
    dnsAndTlsElapsedMs: Date.now() - startedAt,
    tlsElapsedMs: tls.elapsedMs,
  };
}

export async function GET() {
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  if (staff.role !== 'SUPER_ADMIN') {
    return NextResponse.json({ error: 'Super Admin access required.' }, { status: 403 });
  }

  const result = await checkGateway();
  return NextResponse.json(result, {
    headers: { 'Cache-Control': 'no-store, max-age=0' },
  });
}
