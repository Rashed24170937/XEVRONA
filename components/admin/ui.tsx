import { STATUS_TONE } from '@/lib/format';

export function StatCard({ label, value, sub, tone }: { label: string; value: string; sub?: string; tone: 'ink' | 'sand' | 'clay' | 'taupe' }) {
  return (
    <div className={`stat ${tone}`}>
      <span>{label}</span>
      <b>{value}</b>
      {sub && <small>{sub}</small>}
    </div>
  );
}

export const Pill = ({ code, label }: { code: string; label: string }) => <span className={`pill ${STATUS_TONE[code] || 'muted'}`}>{label}</span>;

export function Panel({ title, action, children }: { title: string; action?: React.ReactNode; children: React.ReactNode }) {
  return (
    <section className="panel">
      <div className="panel-head"><h3>{title}</h3>{action}</div>
      {children}
    </section>
  );
}
