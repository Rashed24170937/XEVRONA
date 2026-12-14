const DEFAULT_ORIGIN = 'https://xevrona.shop';

export function isTrustedSameOrigin(req: Request): boolean {
  const requestOrigin = req.headers.get('origin');
  if (!requestOrigin) return false;

  let normalized: string;
  try {
    normalized = new URL(requestOrigin).origin;
  } catch {
    return false;
  }

  const configuredValues = [process.env.NEXT_PUBLIC_SITE_URL, process.env.WEBAUTHN_ORIGIN]
    .filter((value): value is string => Boolean(value));
  if (configuredValues.length === 0) configuredValues.push(DEFAULT_ORIGIN);
  const configured = configuredValues.map((value) => {
    try { return new URL(value).origin; } catch { return ''; }
  });

  if (configured.includes(normalized)) return true;
  if (process.env.NODE_ENV !== 'production') {
    try {
      const host = new URL(normalized).hostname;
      return host === 'localhost' || host === '127.0.0.1';
    } catch {
      return false;
    }
  }
  return false;
}
