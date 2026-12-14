import { isTrustedSameOrigin } from '@/lib/request-security';
import { randomUUID } from 'node:crypto';
import { NextResponse } from 'next/server';
import { S3Client, PutObjectCommand } from '@aws-sdk/client-s3';
import { getStaff } from '@/lib/auth';

export const runtime = 'nodejs';

const allowedTypes: Record<string, string> = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
  'image/avif': 'avif',
};

export async function POST(request: Request) {
  if (!isTrustedSameOrigin(request)) {
    return NextResponse.json({ error: 'Invalid request origin.' }, { status: 403 });
  }
  const contentLength = Number(request.headers.get('content-length') || 0);
  if (contentLength > 9 * 1024 * 1024) {
    return NextResponse.json({ error: 'Upload request is too large.' }, { status: 413 });
  }
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  if (staff.role !== 'SUPER_ADMIN' && !staff.canManageProducts) {
    return NextResponse.json({ error: 'You do not have product-management permission.' }, { status: 403 });
  }

  const form = await request.formData();
  const file = form.get('file');
  if (!(file instanceof File)) return NextResponse.json({ error: 'Choose an image to upload.' }, { status: 400 });
  const extension = allowedTypes[file.type];
  if (!extension) return NextResponse.json({ error: 'Only JPG, PNG, WebP and AVIF images are supported.' }, { status: 415 });
  if (file.size < 1 || file.size > 8 * 1024 * 1024) {
    return NextResponse.json({ error: 'Each image must be smaller than 8 MB.' }, { status: 413 });
  }

  const bytes = Buffer.from(await file.arrayBuffer());
  const validSignature = file.type === 'image/jpeg'
    ? bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff
    : file.type === 'image/png'
      ? bytes.length >= 8 && bytes.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))
      : file.type === 'image/webp'
        ? bytes.length >= 12 && bytes.toString('ascii', 0, 4) === 'RIFF' && bytes.toString('ascii', 8, 12) === 'WEBP'
        : file.type === 'image/avif'
          ? bytes.length >= 16 && bytes.toString('ascii', 4, 8) === 'ftyp' && /avif|avis/.test(bytes.toString('ascii', 8, 32))
          : false;
  if (!validSignature) {
    return NextResponse.json({ error: 'The uploaded file content does not match its image type.' }, { status: 415 });
  }

  const endpoint = process.env.NEON_STORAGE_ENDPOINT;
  const bucket = process.env.NEON_STORAGE_BUCKET || 'xevrona-site-assets';
  const accessKeyId = process.env.NEON_STORAGE_ACCESS_KEY_ID;
  const secretAccessKey = process.env.NEON_STORAGE_SECRET_ACCESS_KEY;
  const region = process.env.NEON_STORAGE_REGION || 'ap-southeast-1';
  if (!endpoint || !accessKeyId || !secretAccessKey) {
    return NextResponse.json({ error: 'Image storage is not configured.' }, { status: 503 });
  }

  const key = `products/${Date.now()}-${randomUUID()}.${extension}`;
  const client = new S3Client({
    region,
    endpoint,
    forcePathStyle: true,
    credentials: { accessKeyId, secretAccessKey },
  });
  try {
    await client.send(new PutObjectCommand({
      Bucket: bucket,
      Key: key,
      Body: bytes,
      ContentType: file.type,
      CacheControl: 'public, max-age=31536000, immutable',
    }));
    const publicUrl = `${endpoint.replace(/\/$/, '')}/${bucket}/${key.split('/').map(encodeURIComponent).join('/')}`;
    return NextResponse.json({ url: publicUrl });
  } catch {
    return NextResponse.json({ error: 'Could not upload the image. Please try again.' }, { status: 502 });
  } finally {
    client.destroy();
  }
}
