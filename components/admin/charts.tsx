// Drawn with SVG, no chart library — light and fast
export function AreaChart({ data }: { data: { label: string; value: number }[] }) {
  const W = 640, H = 230, P = { l: 46, r: 10, t: 12, b: 26 };
  const max = Math.max(...data.map((d) => d.value), 1);
  const nice = Math.ceil(max / 4 / 100) * 100 * 4 || 4;
  const x = (i: number) => P.l + (i * (W - P.l - P.r)) / Math.max(data.length - 1, 1);
  const y = (v: number) => P.t + (1 - v / nice) * (H - P.t - P.b);
  const line = data.map((d, i) => `${i ? 'L' : 'M'}${x(i).toFixed(1)},${y(d.value).toFixed(1)}`).join(' ');
  const area = `${line} L${x(data.length - 1)},${H - P.b} L${x(0)},${H - P.b} Z`;
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="chart" role="img" aria-label="Sales chart">
      <defs>
        <linearGradient id="ag" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#b8a98a" stopOpacity=".55" /><stop offset="1" stopColor="#b8a98a" stopOpacity="0" /></linearGradient>
      </defs>
      {[0, 1, 2, 3, 4].map((t) => {
        const v = (nice / 4) * t;
        return (<g key={t}><line x1={P.l} x2={W - P.r} y1={y(v)} y2={y(v)} stroke="#e8e7e4" /><text x={P.l - 8} y={y(v) + 4} textAnchor="end" fontSize="10" fill="#888">{v >= 1000 ? `${Math.round(v / 1000)}K` : v}</text></g>);
      })}
      <path d={area} fill="url(#ag)" />
      <path d={line} fill="none" stroke="#8d7b5c" strokeWidth="2" strokeLinejoin="round" />
      {data.map((d, i) => (
        <g key={i}>
          <circle cx={x(i)} cy={y(d.value)} r="8" fill="transparent"><title>{`${d.label}: ৳${d.value.toLocaleString('en-IN')}`}</title></circle>
          {i % 5 === 0 && <text x={x(i)} y={H - 7} textAnchor="middle" fontSize="10" fill="#888">{d.label}</text>}
        </g>
      ))}
    </svg>
  );
}

export function BarList({ rows, color = '#b8a98a' }: { rows: { label: string; value: number; note?: string }[]; color?: string }) {
  const max = Math.max(...rows.map((r) => r.value), 1);
  if (!rows.length) return <p className="muted pad">No data yet</p>;
  return (
    <div className="barlist">
      {rows.map((r) => (
        <div key={r.label}>
          <div className="bar-top"><span>{r.label}</span><b>{r.note ?? r.value}</b></div>
          <div className="bar-track"><i style={{ width: `${(r.value / max) * 100}%`, background: color }} /></div>
        </div>
      ))}
    </div>
  );
}
