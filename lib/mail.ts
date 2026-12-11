import { siteUrl } from './format';

type Mail = { to: string | string[]; subject: string; html: string };

export function escapeHtml(value: unknown) {
  const entities: Record<string, string> = {
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  };
  return String(value ?? '').replace(/[&<>"']/g, (char) => entities[char]);
}

// Resend REST API — no separate package needed
export async function sendMail({ to, subject, html }: Mail) {
  const key = process.env.RESEND_API_KEY;
  if (!key) {
    if (process.env.NODE_ENV === 'production') throw new Error('RESEND_API_KEY is not set');
    console.log(`\n[mail:dev] to=${to}\nsubject=${subject}\n${html.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ')}\n`);
    return;
  }
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      from: process.env.MAIL_FROM || 'XEVRONA <noreply@xevrona.shop>',
      to: Array.isArray(to) ? to : [to],
      subject,
      html,
    }),
  });
  if (!res.ok) throw new Error(`Resend ${res.status}: ${await res.text()}`);
}

export function mailLayout(title: string, body: string) {
  return `<div style="background:#f7f7f5;padding:32px 12px;font-family:Arial,Helvetica,sans-serif;color:#151515">
  <div style="max-width:520px;margin:auto;background:#fff;border:1px solid #e8e7e4">
    <div style="background:#171717;color:#e9e7e1;padding:22px 28px;letter-spacing:5px;font-weight:800;font-size:20px">XEVRONA</div>
    <div style="padding:30px 28px;line-height:1.7;font-size:14px">
      <h2 style="margin:0 0 14px;font-size:20px">${escapeHtml(title)}</h2>${body}
    </div>
    <div style="padding:16px 28px;border-top:1px solid #e8e7e4;color:#888;font-size:11px">${siteUrl()}</div>
  </div></div>`;
}

export const otpMail = (code: string, name: string) =>
  mailLayout(
    'Login verification code',
    `<p>Hello ${escapeHtml(name)}, your code:</p>
     <p style="font-size:34px;letter-spacing:10px;font-weight:700;background:#efeee9;padding:14px 18px;display:inline-block;margin:6px 0">${escapeHtml(code)}</p>
     <p style="color:#777">The code is valid for 10 minutes. If you did not try to log in, ignore this email and do not share the code with anyone.</p>`,
  );
