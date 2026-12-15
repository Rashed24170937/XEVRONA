import { NextResponse } from 'next/server';
import { z } from 'zod';
import { getCustomer } from '@/lib/customer-auth';

const coordinatesSchema = z.object({
  latitude: z.number().finite().min(-90).max(90),
  longitude: z.number().finite().min(-180).max(180),
});

type OSMAddress = Record<string, string | undefined>;

export async function POST(req: Request) {
  const customer = await getCustomer();
  if (!customer) return NextResponse.json({ error: 'Please sign in to use your address book.' }, { status: 401 });

  const parsed = coordinatesSchema.safeParse(await req.json().catch(() => null));
  if (!parsed.success) {
    return NextResponse.json({ error: 'Valid location coordinates are required.' }, { status: 400 });
  }

  const { latitude, longitude } = parsed.data;
  const url = new URL('https://nominatim.openstreetmap.org/reverse');
  url.searchParams.set('format', 'jsonv2');
  url.searchParams.set('lat', String(latitude));
  url.searchParams.set('lon', String(longitude));
  url.searchParams.set('addressdetails', '1');
  url.searchParams.set('zoom', '18');

  try {
    const response = await fetch(url, {
      headers: {
        'User-Agent': 'XEVRONA/1.0 (https://xevrona.shop)',
        'Accept-Language': 'en',
      },
      signal: AbortSignal.timeout(10000),
      cache: 'no-store',
    });

    if (!response.ok) {
      return NextResponse.json({ error: 'Could not find an address for this location. Please enter it manually.' }, { status: 502 });
    }

    const result = await response.json() as { address?: OSMAddress; display_name?: string };
    const parts = result.address || {};
    const street = [parts.house_number, parts.road].filter(Boolean).join(' ');
    const locality = [
      parts.neighbourhood,
      parts.suburb,
      parts.quarter,
      parts.village,
      parts.hamlet,
      parts.residential,
    ].find(Boolean);
    const address = [street, locality].filter(Boolean).join(', ') || result.display_name || '';
    const district = [
      parts.city_district,
      parts.district,
      parts.county,
      parts.city,
      parts.town,
      parts.municipality,
      parts.state_district,
      parts.state,
    ].find(Boolean) || '';
    const country = parts.country || 'Bangladesh';
    const postalCode = parts.postcode || '';

    if (!address || !district) {
      return NextResponse.json({
        error: 'Your location was found, but the map could not identify the full address. Please complete the address fields manually.',
        location: { latitude, longitude, address, district, postalCode, country },
      }, { status: 200 });
    }

    return NextResponse.json({
      ok: true,
      location: { latitude, longitude, address, district, postalCode, country },
    });
  } catch {
    return NextResponse.json({ error: 'Address lookup timed out. Please try again or enter your address manually.' }, { status: 504 });
  }
}
