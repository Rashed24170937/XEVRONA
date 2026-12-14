import { requireStaff } from '@/lib/auth';
import { prisma } from '@/lib/prisma';
import { getSettings } from '@/lib/settings';
import { sslConfigured } from '@/lib/sslcommerz';
import { AdminShell } from '@/components/admin/shell';
import { Panel } from '@/components/admin/ui';
import { PasswordSettings } from '@/components/admin/password-settings';
import { PasskeySettings } from '@/components/admin/passkey-settings';
import { SuperAdminRecovery } from '@/components/admin/super-recovery';
import { saveSettings } from '@/app/actions/super';

export const metadata = { title: 'Site Settings', robots: { index: false } };

export default async function SettingsPage({ searchParams }: { searchParams: Promise<{ stepUp?: string }> }) {
  const [me, params] = await Promise.all([requireStaff('super'), searchParams]);
  const [s, passkeys] = await Promise.all([
    getSettings(),
    prisma.staffPasskey.findMany({
      where: { staffId: me.id },
      orderBy: { createdAt: 'desc' },
      select: { id: true, name: true, deviceType: true, backedUp: true, createdAt: true, lastUsedAt: true },
    }),
  ]);
  const T = (name: keyof typeof s, label: string, ph = '') => (
    <label><span className="lbl">{label}</span><input className="field" name={name} defaultValue={s[name]} placeholder={ph} /></label>
  );
  const C = (name: keyof typeof s, label: string) => <label className="check"><input type="checkbox" name={name} defaultChecked={s[name] === 'true'} /> {label}</label>;
  return (
    <AdminShell staff={me} portal="super" title="Settings">
      {params.stepUp === 'required' && <Panel title="Passkey verification required"><p className="muted">For your protection, verify your passkey using the button in the top bar. The verification remains valid for 5 minutes. Then retry the action.</p></Panel>}
      <Panel title="Login & Password Security"><PasswordSettings hasPassword={Boolean(me.passwordHash)} currentEmail={me.email} portal="super" /></Panel>
      <Panel title="Passkeys">
        <PasskeySettings portal="super" passkeys={passkeys.map((key) => ({
          ...key,
          createdAt: key.createdAt.toISOString(),
          lastUsedAt: key.lastUsedAt?.toISOString() ?? null,
        }))} />
      </Panel>
      <Panel title="Super Admin Passkey Recovery"><SuperAdminRecovery /></Panel>
      <form action={saveSettings} className="stack">
        <Panel title="Store Information">
          <div className="form-grid">
            {T('storeName', 'Store name')}{T('tagline', 'Tagline')}{T('phone', 'Support phone')}{T('whatsapp', 'WhatsApp number')}
            {T('email', 'Support email')}{T('facebook', 'Facebook page link', 'https://facebook.com/…')}
            <div className="full">{T('address', 'Address')}</div>
            <div className="full">{T('announcement', 'Top announcement bar (hidden if left empty)')}</div>
          </div>
        </Panel>
        <Panel title="Delivery Charge (৳)">
          <div className="form-grid">{T('shipInside', 'Inside Dhaka')}{T('shipOutside', 'Outside Dhaka')}{T('freeShipOver', 'Free delivery above this amount (0 = off)')}</div>
        </Panel>
        <Panel title="Payment Method">
          <div className="stack">
            {C('codEnabled', 'Cash on Delivery enabled')}
            {C('sslEnabled', 'Online Payment (SSLCommerz) enabled')}
            <p className="muted">SSLCommerz keys: {sslConfigured() ? '✓ configured' : '✗ Set SSLCZ_STORE_ID and SSLCZ_STORE_PASSWORD in the Render Environment'}</p>
            <div className="form-grid">{C('bkashEnabled', 'bKash (manual Send Money)')}{T('bkashNumber', 'bKash number')}{C('nagadEnabled', 'Nagad (manual Send Money)')}{T('nagadNumber', 'Nagad number')}</div>
          </div>
        </Panel>
        <div className="row-end"><button className="button button-dark">Save Settings</button></div>
      </form>
    </AdminShell>
  );
}
