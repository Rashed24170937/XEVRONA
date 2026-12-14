import { isTrustedSameOrigin } from '@/lib/request-security';
import { randomUUID } from 'node:crypto';
import { NextResponse } from 'next/server';
import { DeleteObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { prisma } from '@/lib/prisma';
import { getStaff } from '@/lib/auth';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';
const allowed = new Map([['image/jpeg','jpg'],['image/png','png'],['image/webp','webp']]);
const endpoint = process.env.NEON_STORAGE_ENDPOINT;
const bucket = process.env.NEON_STORAGE_BUCKET || 'xevrona-site-assets';
function storageReady() {
  return Boolean(endpoint && process.env.NEON_STORAGE_ACCESS_KEY_ID && process.env.NEON_STORAGE_SECRET_ACCESS_KEY);
}
function objectKey(value: string | null) {
  if (!value || !endpoint) return null;
  try {
    const u = new URL(value);
    const prefix = '/' + bucket + '/';
    const i = u.pathname.indexOf(prefix);
    return u.origin === new URL(endpoint).origin && i >= 0 ? decodeURIComponent(u.pathname.slice(i + prefix.length)) : null;
  } catch { return null; }
}
export async function POST(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  if (Number(req.headers.get('content-length') || 0) > 6 * 1024 * 1024) return NextResponse.json({ error: 'Upload request is too large.' }, { status: 413 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  if (!storageReady()) return NextResponse.json({ error: 'Profile photo storage is not configured.' }, { status: 503 });
  let client: S3Client | undefined;
  try {
    const form = await req.formData();
    const file = form.get('photo');
    if (!(file instanceof File)) return NextResponse.json({ error: 'Choose a profile photo.' }, { status: 400 });
    const ext = allowed.get(file.type);
    if (!ext) return NextResponse.json({ error: 'Only JPG, PNG and WebP images are supported.' }, { status: 415 });
    if (file.size < 1 || file.size > 5 * 1024 * 1024) return NextResponse.json({ error: 'Image must be 5 MB or smaller.' }, { status: 413 });
    const bytes = Buffer.from(await file.arrayBuffer());
    const valid = file.type === 'image/jpeg' ? bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff : file.type === 'image/png' ? bytes.length >= 8 && bytes.subarray(0, 8).equals(Buffer.from([0x89,0x50,0x4e,0x47,0x0d,0x0a,0x1a,0x0a])) : bytes.length >= 12 && bytes.toString('ascii',0,4) === 'RIFF' && bytes.toString('ascii',8,12) === 'WEBP';
    if (!valid) return NextResponse.json({ error: 'Image content does not match its file type.' }, { status: 415 });
    client = new S3Client({ region: process.env.NEON_STORAGE_REGION || 'ap-southeast-1', endpoint, forcePathStyle: true, credentials: { accessKeyId: process.env.NEON_STORAGE_ACCESS_KEY_ID!, secretAccessKey: process.env.NEON_STORAGE_SECRET_ACCESS_KEY! } });
    const key = 'staff/' + staff.id + '/avatar-' + randomUUID() + '.' + ext;
    await client.send(new PutObjectCommand({ Bucket: bucket, Key: key, Body: bytes, ContentType: file.type, CacheControl: 'public, max-age=31536000, immutable' }));
    const image = endpoint!.replace(/\/$/, '') + '/' + bucket + '/' + key.split('/').map(encodeURIComponent).join('/');
    await prisma.staff.update({ where: { id: staff.id }, data: { image } });
    const oldKey = objectKey(staff.image ?? null);
    if (oldKey && oldKey !== key) { try { await client.send(new DeleteObjectCommand({ Bucket: bucket, Key: oldKey })); } catch {} }
    return NextResponse.json({ ok: true, image });
  } catch (error) {
    console.error('Staff profile photo upload failed', error);
    return NextResponse.json({ error: 'Could not upload the photo. Please try again.' }, { status: 500 });
  } finally { client?.destroy(); }
}
export async function DELETE(req: Request) {
  if (!isTrustedSameOrigin(req)) return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  if (!storageReady()) return NextResponse.json({ error: 'Profile photo storage is not configured.' }, { status: 503 });
  const client = new S3Client({ region: process.env.NEON_STORAGE_REGION || 'ap-southeast-1', endpoint, forcePathStyle: true, credentials: { accessKeyId: process.env.NEON_STORAGE_ACCESS_KEY_ID!, secretAccessKey: process.env.NEON_STORAGE_SECRET_ACCESS_KEY! } });
  try {
    const key = objectKey(staff.image ?? null);
    if (key) await client.send(new DeleteObjectCommand({ Bucket: bucket, Key: key }));
    await prisma.staff.update({ where: { id: staff.id }, data: { image: null } });
    return NextResponse.json({ ok: true });
  } catch (error) {
    console.error('Staff profile photo removal failed', error);
    return NextResponse.json({ error: 'Could not remove the photo. Please try again.' }, { status: 500 });
  } finally { client.destroy(); }
}
