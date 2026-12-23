'use client';

export function PrintButton() {
  return <button type="button" onClick={() => window.print()} style={{ padding: '10px 20px', background: '#102A43', color: 'white', border: 0, borderRadius: 6, cursor: 'pointer' }}>Print / Save PDF</button>;
}
