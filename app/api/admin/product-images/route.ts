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
  const staff = await getStaff();
  if (!staff) return NextResponse.json({ error: 'Please sign in again.' }, { status: 401 });
  if (staff.role !== 'SUPER_ADMIN' && !staff.canCreateProducts && !staff.canEditProducts) {
    return NextResponse.json({ error: 'You do not have permission to upload product images.' }, { status: 403 });
  }

  const form = await request.formData();
  const file = form.get('file');
  if (!(file instanceof File)) return NextResponse.json({ error: 'Choose an image to upload.' }, { status: 400 });
  const extension = allowedTypes[file.type];
  if (!extension) return NextResponse.json({ error: 'Only JPG, PNG, WebP and AVIF images are supported.' }, { status: 415 });
  if (file.size < 1 || file.size > 8 * 1024 * 1024) {
    return NextResponse.json({ error: 'Each image must be smaller than 8 MB.' }, { status: 413 });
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
      Body: Buffer.from(await file.arrayBuffer()),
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
